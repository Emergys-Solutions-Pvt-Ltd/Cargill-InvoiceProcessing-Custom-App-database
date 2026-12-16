-- =====================================================================
-- Database tests for the Invoices grid filters (<app>.usp_invoice_list: search, status, process).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f database/postgres/tests/test_invoice_list.sql
-- Covers: p_process_id keeps only that process (with status and search), NULL = every process,
-- an unknown process returns no row, the three apps accept the parameter.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_module    uuid := (SELECT id FROM app.app_modules WHERE slug = 'GP');
    v_process   uuid := (SELECT id FROM app.processes WHERE is_active ORDER BY sort_order LIMIT 1);
    v_invoice   uuid;
    v_code      text;
    v_status    text;
    v_all       integer;
    v_rows      jsonb[];
BEGIN
    ASSERT v_module IS NOT NULL AND v_process IS NOT NULL, 'seed / master data missing (run seed.sql first)';
    SELECT id, invoice_code, status INTO v_invoice, v_code, v_status
    FROM gpp.gpp_invoices WHERE module_id = v_module ORDER BY reception_date DESC LIMIT 1;
    ASSERT v_invoice IS NOT NULL, 'no GP invoice in the seed';

    UPDATE gpp.gpp_invoices SET process_id = NULL WHERE module_id = v_module;
    UPDATE gpp.gpp_invoices SET process_id = v_process WHERE id = v_invoice;

    -- only the invoice with that process
    SELECT array_agg(invoice) INTO v_rows FROM gpp.usp_invoice_list(p_module_id => v_module, p_page_size => 100, p_process_id => v_process);
    ASSERT cardinality(v_rows) = 1 AND v_rows[1] ->> 'invoice_code' = v_code, 'process filter keeps only that process';
    ASSERT (SELECT total_items FROM gpp.usp_invoice_list(p_module_id => v_module, p_page_size => 100, p_process_id => v_process) LIMIT 1) = 1,
           'total counts the filtered rows';

    -- combined with status and search
    ASSERT (SELECT count(*) FROM gpp.usp_invoice_list(p_module_id => v_module, p_status => v_status, p_search => v_code,
                                                      p_page_size => 100, p_process_id => v_process)) = 1, 'process + status + search';
    ASSERT (SELECT count(*) FROM gpp.usp_invoice_list(p_module_id => v_module, p_status => '__none__',
                                                      p_page_size => 100, p_process_id => v_process)) = 0, 'process + other status';

    -- NULL = every process (same as before the parameter existed)
    SELECT count(*) INTO v_all FROM gpp.gpp_invoices WHERE module_id = v_module;
    ASSERT (SELECT total_items FROM gpp.usp_invoice_list(p_module_id => v_module, p_page_size => 100) LIMIT 1) = v_all,
           'no process filter: every invoice';

    -- unknown process: nothing
    ASSERT NOT EXISTS (SELECT 1 FROM gpp.usp_invoice_list(p_module_id => v_module, p_process_id => gen_random_uuid())),
           'unknown process returns no row';

    -- the other apps accept the parameter too
    PERFORM * FROM sjo.usp_invoice_list(p_module_id => v_module, p_process_id => v_process);
    PERFORM * FROM rospbu.usp_invoice_list(p_module_id => v_module, p_process_id => v_process);

    RAISE NOTICE 'test_invoice_list: all assertions passed';
END $$;

ROLLBACK;
