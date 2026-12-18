-- =====================================================================
-- Database tests for the optional process filter of the invoice list
-- (latam_v3.usp_gpp_invoice_list / usp_sjo_invoice_list / usp_rospbu_invoice_list, parameter p_process_id).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f database/postgres/tests/test_invoice_list_process.sql
-- Needs the module seed (seed/seed.sql) and at least 2 invoices per app in one module.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_app       text;
    v_slug      text;
    v_module    uuid;
    v_proc_a    uuid;
    v_proc_b    uuid;
    v_ids       uuid[];
    v_all       integer;
    v_n         integer;
    v_rows      integer;
    v_bad       integer;
BEGIN
    INSERT INTO latam_v3.app_processes (code, name) VALUES ('ZZ_PA', 'ZZ Process A') RETURNING id INTO v_proc_a;
    INSERT INTO latam_v3.app_processes (code, name) VALUES ('ZZ_PB', 'ZZ Process B') RETURNING id INTO v_proc_b;

    FOREACH v_app IN ARRAY ARRAY['gpp', 'sjo', 'rospbu'] LOOP
        v_slug := CASE v_app WHEN 'gpp' THEN 'GP' ELSE v_app END;
        v_module := (SELECT id FROM latam_v3.app_modules WHERE slug = v_slug);
        ASSERT v_module IS NOT NULL, v_app || ': module missing (run seed/seed.sql first)';

        -- exactly one signature, process id is the last parameter
        SELECT count(*) INTO v_n FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
         WHERE n.nspname = 'latam_v3' AND p.proname = format('usp_%s_invoice_list', v_app);
        ASSERT v_n = 1, v_app || ': expected one signature, found ' || v_n;
        ASSERT (SELECT pg_get_function_identity_arguments(p.oid) LIKE '%, p_process_id uuid'
                  FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
                 WHERE n.nspname = 'latam_v3' AND p.proname = format('usp_%s_invoice_list', v_app)),
            v_app || ': p_process_id must be the last parameter';

        -- give 2 invoices of the module process A, 1 invoice process B, the rest none
        EXECUTE format('SELECT array_agg(id) FROM (SELECT id FROM latam_v3.%I WHERE module_id = $1 ORDER BY id LIMIT 3) t',
                       v_app || '_invoices') INTO v_ids USING v_module;
        ASSERT coalesce(array_length(v_ids, 1), 0) = 3, v_app || ': need at least 3 invoices in the module';
        EXECUTE format('UPDATE latam_v3.%I SET process_id = NULL WHERE module_id = $1', v_app || '_invoices') USING v_module;
        EXECUTE format('UPDATE latam_v3.%I SET process_id = $2 WHERE id = ANY($1[1:2])', v_app || '_invoices') USING v_ids, v_proc_a;
        EXECUTE format('UPDATE latam_v3.%I SET process_id = $2 WHERE id = $1[3]', v_app || '_invoices') USING v_ids, v_proc_b;

        -- NULL (and omitted) = all rows
        EXECUTE format('SELECT max(total_items) FROM latam_v3.usp_%s_invoice_list($1, NULL, ''ALL'', 1, 100, NULL)', v_app)
            INTO v_all USING v_module;
        EXECUTE format('SELECT max(total_items) FROM latam_v3.usp_%s_invoice_list($1)', v_app) INTO v_n USING v_module;
        ASSERT v_all >= 3 AND v_all = v_n, v_app || ': NULL / omitted must return all rows';

        -- a process id filters
        EXECUTE format('SELECT count(*), max(total_items), count(*) FILTER (WHERE (invoice->>''process_id'')::uuid <> $2)
                          FROM latam_v3.usp_%s_invoice_list($1, NULL, ''ALL'', 1, 100, $2)', v_app)
            INTO v_rows, v_n, v_bad USING v_module, v_proc_a;
        ASSERT v_rows = 2 AND v_n = 2 AND v_bad = 0, v_app || ': process A must return its 2 invoices, got ' || v_rows;
        EXECUTE format('SELECT count(*) FROM latam_v3.usp_%s_invoice_list($1, NULL, ''ALL'', 1, 100, $2)', v_app)
            INTO v_rows USING v_module, v_proc_b;
        ASSERT v_rows = 1, v_app || ': process B must return 1 invoice, got ' || v_rows;

        -- unknown id = 0 rows
        EXECUTE format('SELECT count(*) FROM latam_v3.usp_%s_invoice_list($1, NULL, ''ALL'', 1, 100, gen_random_uuid())', v_app)
            INTO v_rows USING v_module;
        ASSERT v_rows = 0, v_app || ': unknown process must return 0 rows, got ' || v_rows;

        -- combines with the status filter
        EXECUTE format('SELECT count(*) FROM latam_v3.usp_%s_invoice_list($1, NULL, ''ZZ-NO-SUCH-STATUS'', 1, 100, $2)', v_app)
            INTO v_rows USING v_module, v_proc_a;
        ASSERT v_rows = 0, v_app || ': process + status must both apply';
    END LOOP;
END $$;

ROLLBACK;
\echo test_invoice_list_process: OK
