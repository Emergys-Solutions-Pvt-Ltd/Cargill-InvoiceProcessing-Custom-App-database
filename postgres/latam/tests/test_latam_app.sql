-- latam: HAND-WRITTEN
-- =====================================================================
-- test_latam_app.sql - the app functions on latam with the dummy invoices (seed/dummy_invoices.sql), per app:
-- list, detail, CCPP (GP), lookups, field access, workflow options + one transition per invoice and option kind, assignee,
-- update fields, create batch, audit and status history, list view. Business refusals (CA4xx: guard not met, required field,
-- not allowed) are counted, not failures; any other error fails the test. Runs in a transaction that is rolled back.
--   psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/latam/tests/test_latam_app.sql
-- =====================================================================
\set ON_ERROR_STOP on
BEGIN;
SET LOCAL client_min_messages = notice;

DO $$
DECLARE
    a          record;
    inv        record;
    opt        record;
    u          uuid;
    v_admin    uuid := (SELECT id FROM latam.app_auth_users WHERE role = 'Admin' ORDER BY created_at LIMIT 1);
    v_module   uuid;
    v_n        bigint;
    v_res      record;
    v_ok       int;
    v_refused  int;
    v_bugs     text[] := '{}';
    v_tried    int;
    v_codes    text;
    v_state    text;
    v_msg      text;
    v_detail   text;
BEGIN
    FOR a IN SELECT code, db_schema FROM latam.app_applications WHERE db_schema IN ('gpp', 'sjo', 'rospbu') ORDER BY db_schema LOOP
        v_module := (SELECT m.id FROM latam.app_modules m WHERE m.application_id = (SELECT id FROM latam.app_applications WHERE code = a.code)
                     ORDER BY (m.slug = a.code) DESC, m.slug LIMIT 1);

        -- list (all dummy invoices on one page) and total
        EXECUTE format('SELECT count(*), max(total_items) FROM latam.usp_%s_invoice_list($1, p_page_size => 100)', a.db_schema)
            INTO v_res USING v_module;
        ASSERT v_res.count > 0, a.code || ': list is empty';
        RAISE NOTICE '% list: % rows (total_items %)', a.code, v_res.count, v_res.max;

        -- detail of every dummy invoice
        v_n := 0;
        FOR inv IN EXECUTE format('SELECT id, invoice_code, row_version FROM latam.vw_%s_invoices WHERE sf_id LIKE ''DMY%%''', a.db_schema) LOOP
            EXECUTE format('SELECT count(*) FROM latam.usp_%s_invoice_get_by_code($1)', a.db_schema) INTO v_res USING inv.invoice_code;
            ASSERT v_res.count = 1, a.code || ': no detail for ' || inv.invoice_code;
            v_n := v_n + 1;
        END LOOP;
        RAISE NOTICE '% detail: % invoices read', a.code, v_n;

        -- field access, audit, status history on one invoice
        EXECUTE format('SELECT id, invoice_code FROM latam.vw_%s_invoices WHERE sf_id LIKE ''DMY%%'' ORDER BY invoice_code LIMIT 1', a.db_schema) INTO inv;
        SELECT count(*) INTO v_n FROM latam.usp_field_access_get(a.code, inv.id, v_admin);
        RAISE NOTICE '% field access (admin, %): % fields', a.code, inv.invoice_code, v_n;
        EXECUTE format('SELECT count(*) FROM latam.usp_%s_invoice_audit_list($1)', a.db_schema) INTO v_n USING inv.invoice_code;
        SELECT count(*) INTO v_n FROM latam.usp_invoice_status_history_list(a.code, inv.id);

        -- workflow: for every dummy invoice, options for the owner team's members (else admin) and one transition per option kind
        v_ok := 0; v_refused := 0; v_tried := 0;
        FOR inv IN EXECUTE format('SELECT i.id, i.invoice_code, i.status, i.team_id, i.row_version FROM latam.vw_%s_invoices i WHERE i.sf_id LIKE ''DMY%%'' ORDER BY i.invoice_code', a.db_schema) LOOP
            FOR u IN SELECT tm.user_id FROM latam.app_team_members tm WHERE tm.team_id = inv.team_id
                     UNION ALL SELECT v_admin LIMIT 3 LOOP
                FOR opt IN SELECT DISTINCT ON (o.action_kind) o.* FROM latam.usp_workflow_options_get(a.code, inv.id, u) o
                           WHERE NOT coalesce(o.is_current, false) ORDER BY o.action_kind, o.sort_order LOOP
                    v_tried := v_tried + 1;
                    BEGIN
                        PERFORM latam.usp_invoice_transition(a.code, inv.id, opt.transition_id, opt.to_status, u,
                                    jsonb_build_object('comment', 'latam test', 'rejectReason', 'Test', 'pendingReason', 'Test'), inv.row_version);
                        v_ok := v_ok + 1;
                        RAISE EXCEPTION USING ERRCODE = 'ZZ999';   -- undo this transition, keep testing from the same state
                    EXCEPTION WHEN OTHERS THEN
                        GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
                        IF v_state LIKE 'CA4%' THEN v_refused := v_refused + 1;
                        ELSIF v_state <> 'ZZ999' THEN v_bugs := v_bugs || format('%s transition %s %s->%s: %s %s', a.code, inv.invoice_code, inv.status, opt.to_status, v_state, v_msg);
                        END IF;
                    END;
                END LOOP;
                EXIT WHEN v_tried > 0 AND u <> v_admin;
            END LOOP;
        END LOOP;
        RAISE NOTICE '% workflow: % transitions tried, % done, % refused by rules (CA4xx)', a.code, v_tried, v_ok, v_refused;
        -- coverage (B2 finding H-BE-DB-004): every dummy invoice in a status that has transitions must offer one to a member of its owner team
        EXECUTE format($q$
            SELECT count(*) FILTER (WHERE i.team_id IS NULL) AS no_team,
                   count(*) FILTER (WHERE NOT EXISTS (
                       SELECT 1 FROM latam.app_team_members tm
                       CROSS JOIN LATERAL latam.usp_workflow_options_get($1, i.id, tm.user_id) o
                       WHERE tm.team_id = i.team_id AND NOT coalesce(o.is_current, false))) AS no_option
            FROM latam.vw_%s_invoices i WHERE i.sf_id LIKE 'DMY%%'$q$, a.db_schema) INTO v_res USING a.code;
        RAISE NOTICE '% coverage: % dummy invoices without owner team, % without any transition offered to their team', a.code, v_res.no_team, v_res.no_option;
        ASSERT v_res.no_team = 0, a.code || ': dummy invoices without owner team';

        -- assignee (first assign-capable role) on one invoice, as admin
        BEGIN
            EXECUTE format('SELECT id FROM latam.vw_%s_invoices WHERE sf_id LIKE ''DMY%%'' ORDER BY invoice_code LIMIT 1', a.db_schema) INTO inv;
            PERFORM latam.usp_invoice_assignee_set(a.code, inv.id,
                        (SELECT r.code FROM latam.app_workflow_roles r JOIN latam.app_applications ap ON ap.id = r.application_id
                         WHERE ap.code = a.code AND r.is_active AND r.code = 'ASSIGNED_USER'), v_admin, v_admin);
            RAISE EXCEPTION USING ERRCODE = 'ZZ999';
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
            IF v_state NOT LIKE 'CA4%' AND v_state <> 'ZZ999' THEN v_bugs := v_bugs || format('%s assignee_set: %s %s', a.code, v_state, v_msg); END IF;
            RAISE NOTICE '% assignee_set: %', a.code, CASE WHEN v_state = 'ZZ999' THEN 'ok' ELSE v_state || ' ' || v_msg END;
        END;

        -- update fields (one simple text field) as admin, with the optimistic lock
        BEGIN
            EXECUTE format('SELECT invoice_code, row_version FROM latam.vw_%s_invoices WHERE sf_id LIKE ''DMY%%'' ORDER BY invoice_code LIMIT 1', a.db_schema) INTO inv;
            EXECUTE format('SELECT * FROM latam.usp_%s_invoice_update_fields($1, $2, $3, $4)', a.db_schema) INTO v_res
                USING inv.invoice_code,
                      CASE a.db_schema WHEN 'gpp' THEN jsonb_build_object('observation', 'latam test',
                                                       'cuit', (SELECT name FROM latam.ros_cuit WHERE id LIKE 'DMY%' ORDER BY id DESC LIMIT 1))
                                       WHEN 'sjo' THEN '{"of_number": 123, "general_comment": "latam test"}'::jsonb
                                       ELSE '{"general_comment": "latam test"}'::jsonb END,
                      v_admin, inv.row_version;
            RAISE NOTICE '% update_fields: %', a.code, row_to_json(v_res);
            RAISE EXCEPTION USING ERRCODE = 'ZZ999';
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT, v_detail = PG_EXCEPTION_DETAIL;
            IF v_state NOT LIKE 'CA4%' AND v_state <> 'ZZ999' THEN v_bugs := v_bugs || format('%s update_fields: %s %s', a.code, v_state, v_msg); END IF;
            IF v_state <> 'ZZ999' THEN RAISE NOTICE '% update_fields: % % %', a.code, v_state, v_msg, coalesce(v_detail, ''); END IF;
        END;

        -- create batch: one new invoice (vendor = an existing dummy CUIT: GP ros_cuit, SJO sjo_cuit, ROSPBU rospbu_cuit), then read it back
        BEGIN
            EXECUTE format('SELECT count(*) FROM latam.usp_%s_invoice_create_batch($1, $2, $3)', a.db_schema) INTO v_n
                USING v_module, v_admin, jsonb_build_array(jsonb_build_object(
                    'row_no', 1, 'invoice_code', 'TEST-LF-' || upper(a.db_schema), 'vendor_name', 'Proveedor Test', 'amount', 123.45,
                    'cuit', CASE a.db_schema WHEN 'sjo' THEN (SELECT name FROM latam.sjo_cuit WHERE id LIKE 'DMY%' ORDER BY id LIMIT 1)
                                             WHEN 'rospbu' THEN (SELECT name FROM latam.rospbu_cuit WHERE id LIKE 'DMY%' ORDER BY id LIMIT 1)
                                             ELSE (SELECT name FROM latam.ros_cuit WHERE id LIKE 'DMY%' ORDER BY id LIMIT 1) END,
                    'reception_date', current_date::text,
                    'sjo_country', (SELECT name FROM latam.app_countries ORDER BY sort_order, name LIMIT 1),
                    'sjo_business_unit', (SELECT name FROM latam.app_business_units ORDER BY sort_order, name LIMIT 1),
                    'sjo_erp', (SELECT name FROM latam.sjo_erp_systems ORDER BY sort_order, name LIMIT 1),
                    'id_fiscal', (SELECT name FROM latam.sjo_cuit WHERE id LIKE 'DMY%' ORDER BY id LIMIT 1)));
            EXECUTE format('SELECT count(*) FROM latam.usp_%s_invoice_get_by_code($1)', a.db_schema) INTO v_n USING 'TEST-LF-' || upper(a.db_schema);
            ASSERT v_n = 1, a.code || ': created invoice not readable';
            EXECUTE format('SELECT count(*) FROM latam.vw_%s_invoices WHERE invoice_code = $1 AND id IS NOT NULL AND sf_id LIKE ''APP%%''', a.db_schema)
                INTO v_n USING 'TEST-LF-' || upper(a.db_schema);
            ASSERT v_n = 1, a.code || ': created invoice has no APP id / companion';
            RAISE NOTICE '% create_batch: ok (new Salesforce-style id + companion)', a.code;
            RAISE EXCEPTION USING ERRCODE = 'ZZ999';
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
            IF v_state <> 'ZZ999' THEN v_bugs := v_bugs || format('%s create_batch: %s %s', a.code, v_state, v_msg); END IF;
        END;

        -- list view (Invoices page with views)
        BEGIN
            PERFORM latam.usp_invoice_view_run(v_module, v_admin);
        EXCEPTION WHEN OTHERS THEN
            GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
            IF v_state NOT LIKE 'CA4%' THEN v_bugs := v_bugs || format('%s invoice_view_run: %s %s', a.code, v_state, v_msg); END IF;
        END;
    END LOOP;

    -- GP CCPP list + save (insert, then update) on a dummy invoice with CCPP lines
    SELECT i.invoice_code INTO inv FROM latam.vw_gpp_invoices i WHERE EXISTS (SELECT 1 FROM latam.vw_gpp_invoice_ccpps c WHERE c.invoice_id = i.id) LIMIT 1;
    SELECT count(*) INTO v_n FROM latam.usp_gpp_ccpp_list(inv.invoice_code);
    ASSERT v_n >= 2, 'GP CCPP list: expected the 2 dummy lines';
    BEGIN
        PERFORM latam.usp_gpp_ccpp_save(inv.invoice_code, v_admin, 'Soja', 'Abierto', p_line_amount => 99.5, p_order_number => '700999');
        SELECT count(*) INTO v_n FROM latam.usp_gpp_ccpp_list(inv.invoice_code);
        RAISE NOTICE 'GP ccpp_save (new line): % lines now', v_n;
    EXCEPTION WHEN OTHERS THEN
        GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_msg = MESSAGE_TEXT;
        IF v_state NOT LIKE 'CA4%' THEN v_bugs := v_bugs || format('GP ccpp_save: %s %s', v_state, v_msg); END IF;
        RAISE NOTICE 'GP ccpp_save: % %', v_state, v_msg;
    END;
    -- product / status optional (H-OR-DB-016): create with NULL, then a whole-row update with NULL keeps the other columns
    SELECT * INTO v_res FROM latam.usp_gpp_ccpp_save(inv.invoice_code, v_admin, NULL, NULL, p_cuit => '30-71000001-1', p_name => 'CCPP-LF-TEST',
                                                            p_line_amount => 99.5, p_order_number => '700998', p_line_description => 'null product/status');
    ASSERT v_res.id IS NOT NULL, 'GP ccpp_save: create with NULL product / status returned no row';
    PERFORM latam.usp_gpp_ccpp_save(inv.invoice_code, v_admin, NULL, NULL, p_id => v_res.id, p_cuit => '30-71000001-1', p_name => 'CCPP-LF-TEST',
                                          p_line_amount => 100.25, p_order_number => '700998', p_line_description => 'null product/status');
    SELECT count(*) INTO v_n FROM latam.vw_gpp_invoice_ccpps c
    WHERE c.id = v_res.id AND c.line_amount = 100.25 AND c.cuit = '30-71000001-1' AND c.name = 'CCPP-LF-TEST' AND c.order_number = '700998'
      AND c.line_description = 'null product/status';
    ASSERT v_n = 1, 'GP ccpp_save: whole-row update with NULL product / status lost a column';
    RAISE NOTICE 'GP ccpp_save: NULL product / status ok (create + whole-row update, other columns kept)';

    -- lookups per app (vendors)
    SELECT jsonb_array_length(l.vendors) INTO v_n FROM latam.usp_lookup_get_all('sjo') l;
    ASSERT v_n >= 6, 'lookups sjo: expected the 6 dummy vendors';
    SELECT jsonb_array_length(l.vendors) INTO v_n FROM latam.usp_lookup_get_all('GP') l;
    ASSERT v_n >= 6, 'lookups GP: expected the 6 dummy ros_cuit vendors';
    SELECT count(*) INTO v_n FROM latam.usp_lookup_get_all('GP') l, jsonb_array_elements(l.vendors) e
    WHERE NOT EXISTS (SELECT 1 FROM latam.ros_cuit c WHERE c.name = e ->> 'cuit');
    ASSERT v_n = 0, 'lookups GP: a vendor that is not a ros_cuit row';
    RAISE NOTICE 'lookups: sjo + GP (ros_cuit) vendors ok';

    -- GP vendor = ros_cuit (H-OR-DB-015): every dummy GP invoice has a vendor; the summary shows its name + CUIT; a CUIT save repoints the lookup
    SELECT count(*) INTO v_n FROM latam.vw_gpp_invoices i WHERE i.sf_id LIKE 'DMY%'
      AND (i.vendor_id IS NULL OR latam.ufn_lf_vendor_sf_id('gpp', i.vendor_id) IS NULL);
    ASSERT v_n = 0, 'GP vendor: dummy invoices without a ros_cuit vendor';
    SELECT count(*) INTO v_n FROM latam.vw_gpp_invoice_summary s WHERE s.invoice_code LIKE 'DMY-GP-%' AND (s.vendor_name IS NULL OR s.cuit IS NULL);
    ASSERT v_n = 0, 'GP vendor: summary without vendor name / CUIT';
    BEGIN
        SELECT invoice_code, row_version, vendor_id, sf_id INTO inv FROM latam.vw_gpp_invoices WHERE sf_id LIKE 'DMY%' ORDER BY invoice_code LIMIT 1;
        SELECT * INTO v_res FROM latam.usp_gpp_invoice_update_fields(inv.invoice_code,
            jsonb_build_object('cuit', (SELECT c.name FROM latam.ros_cuit c WHERE c.id LIKE 'DMY%' AND latam.ufn_lf_text_uuid(c.id) <> inv.vendor_id ORDER BY c.id LIMIT 1)),
            v_admin, inv.row_version);
        SELECT count(*) INTO v_n FROM latam.gp_invoice g JOIN latam.ros_cuit c ON c.id = g.bmcrf_cuit__c
        WHERE g.id = inv.sf_id AND latam.ufn_lf_text_uuid(c.id) <> inv.vendor_id
          AND g.bmcrf_cuit_formula__c = c.name AND g.bmcrf_vendor_name__c = c.bmcrf_vendor_name__c;
        ASSERT v_n = 1, 'GP vendor: CUIT save did not repoint bmcrf_cuit__c (+ formula fields): ' || row_to_json(v_res)::text;
        SELECT row_version INTO v_n FROM latam.vw_gpp_invoices WHERE sf_id = inv.sf_id;
        BEGIN
            PERFORM latam.usp_gpp_invoice_update_fields(inv.invoice_code, '{"cuit": "30-99999999-9"}'::jsonb, v_admin, v_n::int);
            ASSERT false, 'GP vendor: an unknown CUIT was accepted';
        EXCEPTION WHEN SQLSTATE 'CA400' THEN
            GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
            ASSERT v_detail LIKE '%No vendor with this CUIT%', 'GP vendor: unexpected error for an unknown CUIT: ' || coalesce(v_detail, '');
        END;
        RAISE NOTICE 'GP vendor: ros_cuit lookup, summary, CUIT save ok; unknown CUIT -> CA400 %', v_detail;
        RAISE EXCEPTION USING ERRCODE = 'ZZ999';
    EXCEPTION WHEN SQLSTATE 'ZZ999' THEN NULL;
    END;

    -- typed sheet columns (H-OR-DB-018)
    -- 1. column types are the approved ones; the views give the same values as the typed sheet columns
    SELECT count(*) INTO v_n FROM information_schema.columns WHERE table_schema = 'latam'
      AND (table_name, column_name, data_type) IN (('gp_invoice', 'bmcrf_invoice_total__c', 'numeric'), ('gp_invoice', 'bmcrf_credit_note__c', 'boolean'),
           ('gp_invoice', 'createddate', 'timestamp with time zone'), ('gp_invoice', 'bmcrf_invoice_date__c', 'date'), ('gp_invoice', 'id', 'character varying'),
           ('sjo_invoice', 'sjo_settlement_number__c', 'character varying'), ('rospbu_invoice', 'rospbu_settlement_number__c', 'character varying'));
    ASSERT v_n = 7, 'typed: unexpected column types (' || v_n || ' of 7)';
    SELECT count(*) INTO v_n FROM latam.vw_gpp_invoices v JOIN latam.gp_invoice g ON g.id = v.sf_id
    WHERE v.sf_id LIKE 'DMY%' AND (v.amount IS DISTINCT FROM g.bmcrf_invoice_total__c OR v.credit_note IS DISTINCT FROM coalesce(g.bmcrf_credit_note__c, false)
                                   OR v.invoice_date IS DISTINCT FROM g.bmcrf_invoice_date__c);
    ASSERT v_n = 0, 'typed: GP view values differ from the typed sheet columns';
    BEGIN   -- a typed write round-trips (numeric, boolean, date)
        SELECT sf_id INTO inv FROM latam.vw_gpp_invoices WHERE sf_id LIKE 'DMY%' ORDER BY sf_id LIMIT 1;
        UPDATE latam.vw_gpp_invoices SET amount = 1234.56, credit_note = true, invoice_date = DATE '2026-01-31' WHERE sf_id = inv.sf_id;
        SELECT count(*) INTO v_n FROM latam.gp_invoice WHERE id = inv.sf_id
          AND bmcrf_invoice_total__c = 1234.56 AND bmcrf_credit_note__c AND bmcrf_invoice_date__c = DATE '2026-01-31';
        ASSERT v_n = 1, 'typed: write through the view did not store typed values';
        RAISE EXCEPTION USING ERRCODE = 'ZZ999';
    EXCEPTION WHEN SQLSTATE 'ZZ999' THEN NULL;
    END;
    -- 2. every app user has an 18-character sf_user_id ('APP...' when made in the app); a user lookup the app writes holds it
    SELECT count(*) INTO v_n FROM latam.app_auth_users WHERE sf_user_id IS NULL OR length(sf_user_id) <> 18;
    ASSERT v_n = 0, 'APP sf_user_id: users without an 18-character sf_user_id';
    BEGIN
        SELECT id, sf_user_id INTO opt FROM latam.app_auth_users WHERE sf_user_id LIKE 'APP%' ORDER BY created_at LIMIT 1;
        SELECT sf_id INTO inv FROM latam.vw_sjo_invoices WHERE sf_id LIKE 'DMY%' ORDER BY sf_id LIMIT 1;
        UPDATE latam.vw_sjo_invoices SET approver_id = opt.id WHERE sf_id = inv.sf_id;
        SELECT count(*) INTO v_n FROM latam.sjo_invoice WHERE id = inv.sf_id AND sjo_approver__c = opt.sf_user_id;
        ASSERT v_n = 1, 'APP sf_user_id: the SJO approver lookup does not hold the APP id';
        SELECT count(*) INTO v_n FROM latam.vw_sjo_invoices WHERE sf_id = inv.sf_id AND approver_id = opt.id;
        ASSERT v_n = 1, 'APP sf_user_id: the approver does not read back';
        RAISE NOTICE 'typed: APP user lookup ok (% characters)', length(opt.sf_user_id);
        RAISE EXCEPTION USING ERRCODE = 'ZZ999';
    EXCEPTION WHEN SQLSTATE 'ZZ999' THEN NULL;
    END;
    -- 3. SJO unknown CUIT -> CA400 field error (as GP)
    SELECT invoice_code, row_version INTO inv FROM latam.vw_sjo_invoices WHERE sf_id LIKE 'DMY%' ORDER BY invoice_code LIMIT 1;
    BEGIN
        PERFORM latam.usp_sjo_invoice_update_fields(inv.invoice_code, '{"id_fiscal": "99-99999999-9"}'::jsonb, v_admin, inv.row_version);
        ASSERT false, 'SJO unknown CUIT was accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
        ASSERT v_detail LIKE '%"id_fiscal": "No vendor with this CUIT"%', 'SJO unknown CUIT: unexpected detail ' || coalesce(v_detail, '');
        ASSERT v_detail::jsonb #>> '{fieldErrorCodes,id_fiscal,code}' = 'unknown_cuit', 'SJO unknown CUIT: no fieldErrorCodes ' || v_detail;
        RAISE NOTICE 'typed: SJO unknown CUIT -> CA400 %', v_detail;
    END;
    -- 4. over-long value (GP 1st invoice number: Salesforce length 5) -> CA400 field error, nothing saved
    SELECT invoice_code, row_version, sf_id INTO inv FROM latam.vw_gpp_invoices WHERE sf_id LIKE 'DMY%' ORDER BY invoice_code LIMIT 1;
    BEGIN
        PERFORM latam.usp_gpp_invoice_update_fields(inv.invoice_code, '{"first_invoice_number": "123456"}'::jsonb, v_admin, inv.row_version);
        ASSERT false, 'over-long first_invoice_number was accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
        ASSERT v_detail LIKE '%"first_invoice_number": "Too long (max 5 characters)"%', 'over-long: unexpected detail ' || coalesce(v_detail, '');
        ASSERT v_detail::jsonb -> 'fieldErrorCodes' -> 'first_invoice_number' = '{"code": "too_long", "params": {"max": 5}}'::jsonb, 'over-long: fieldErrorCodes ' || v_detail;
        RAISE NOTICE 'typed: over-long value -> CA400 %', v_detail;
    END;
    SELECT count(*) INTO v_n FROM latam.gp_invoice WHERE id = inv.sf_id AND bmcrf_1_invoice_number__c = '123456';
    ASSERT v_n = 0, 'over-long value was stored';
    -- 5. over-long CCPP name (Salesforce 80) through ccpp_save -> CA400
    BEGIN
        PERFORM latam.usp_gpp_ccpp_save(inv.invoice_code, v_admin, NULL, NULL, p_name => repeat('x', 81));
        ASSERT false, 'over-long CCPP name was accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
        ASSERT v_detail LIKE '%"name": "Too long (max 80 characters)"%', 'CCPP over-long: unexpected detail ' || coalesce(v_detail, '');
        ASSERT v_detail::jsonb -> 'fieldErrorCodes' -> 'name' = '{"code": "too_long", "params": {"max": 80}}'::jsonb, 'CCPP over-long: fieldErrorCodes ' || v_detail;
        RAISE NOTICE 'typed: over-long CCPP name -> CA400 %', v_detail;
    END;

    -- field error codes (H-OR-DB-019): every catalog text maps to its code; real calls give both objects with the same keys
    SELECT count(*) INTO v_n FROM (VALUES
        ('Cannot be saved here', 'not_allowed'), ('Not available for you on this invoice', 'hidden'), ('Read-only for you on this invoice', 'read_only'),
        ('Required', 'required'), ('Cannot be empty', 'empty'), ('Too long (max 12 characters)', 'too_long'), ('Invalid value', 'invalid_value'),
        ('Cannot be negative', 'negative'), ('Process does not exist or is inactive', 'unknown_process'), ('Country does not exist or is inactive', 'unknown_country'),
        ('BU does not exist or is inactive', 'unknown_bu'), ('ERP does not exist or is inactive', 'unknown_erp'), ('City does not exist', 'unknown_city'),
        ('User does not exist or is not active', 'unknown_user'), ('No vendor with this CUIT', 'unknown_cuit'), ('something new', 'other')) t(txt, code)
    WHERE latam.ufn_lf_field_error_code(t.txt) ->> 'code' IS DISTINCT FROM t.code;
    ASSERT v_n = 0, 'field error codes: ' || v_n || ' catalog texts map to the wrong code';
    -- a key the save does not accept -> not_allowed (first raise site)
    SELECT invoice_code, row_version INTO inv FROM latam.vw_sjo_invoices WHERE sf_id LIKE 'DMY%' ORDER BY invoice_code LIMIT 1;
    BEGIN
        PERFORM latam.usp_sjo_invoice_update_fields(inv.invoice_code, '{"no_such_field": "x"}'::jsonb, v_admin, inv.row_version);
        ASSERT false, 'unknown key was accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
        ASSERT v_detail::jsonb #>> '{fieldErrorCodes,no_such_field,code}' = 'not_allowed', 'not_allowed: ' || coalesce(v_detail, '');
    END;
    -- field access: an active non-admin user who may not edit the field -> read_only / hidden, codes keyed like fieldErrors
    SELECT x.id INTO u FROM latam.app_auth_users x WHERE x.role <> 'Admin' AND x.status = 'Active' ORDER BY x.email LIMIT 1;
    BEGIN
        PERFORM latam.usp_sjo_invoice_update_fields(inv.invoice_code, '{"general_comment": "x", "of_number": 7}'::jsonb, u, inv.row_version);
        RAISE NOTICE 'field access: non-admin save accepted (user may edit these fields)';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        GET STACKED DIAGNOSTICS v_detail = PG_EXCEPTION_DETAIL;
        ASSERT (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_detail::jsonb -> 'fieldErrors') k)
             = (SELECT array_agg(k ORDER BY k) FROM jsonb_object_keys(v_detail::jsonb -> 'fieldErrorCodes') k), 'field access: keys differ ' || v_detail;
        ASSERT NOT EXISTS (SELECT 1 FROM jsonb_each(v_detail::jsonb -> 'fieldErrorCodes') e WHERE e.value ->> 'code' NOT IN ('read_only', 'hidden', 'required')),
               'field access: unexpected code ' || v_detail;
        RAISE NOTICE 'field error codes: field access -> %', v_detail::jsonb -> 'fieldErrorCodes';
    END;
    RAISE NOTICE 'field error codes: catalog, not_allowed, too_long, unknown_cuit ok';

    IF cardinality(v_bugs) > 0 THEN
        RAISE EXCEPTION E'latam app test FAILED (% problems):\n%', cardinality(v_bugs), array_to_string(v_bugs, E'\n');
    END IF;
    RAISE NOTICE 'latam app test PASSED';
END $$;

ROLLBACK;
