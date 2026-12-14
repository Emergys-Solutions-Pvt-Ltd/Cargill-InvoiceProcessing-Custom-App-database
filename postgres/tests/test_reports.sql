-- =====================================================================
-- Database tests for the Reports tab and report builder ("LATAM_V2".reports, "LATAM_V2".report_views, "LATAM_V2".report_subscriptions,
-- "LATAM_V2".usp_report_list / _get / _create / _update / _delete / _subscribe / _field_list / _run).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f database/postgres/tests/test_reports.sql
-- Each block uses ASSERT; the first failure aborts the script with a message.
-- Needs the users admin / GP and the modules GP / sjo (seed.sql); works with any invoice data.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_module   uuid := (SELECT id FROM app.app_modules WHERE slug = 'GP');
    v_other    uuid := (SELECT id FROM app.app_modules WHERE slug = 'sjo');
    v_admin    uuid := (SELECT id FROM app_auth.users WHERE username = 'admin');
    v_user     uuid := (SELECT id FROM app_auth.users WHERE username = 'GP');
    v_def      jsonb := '{"columns":["invoice_code","status"]}';
    v_pub      "LATAM_V2".udt_report_result;
    v_priv     "LATAM_V2".udt_report_result;
    v_old      uuid;
    v_r        "LATAM_V2".udt_report_result;
    v_run      "LATAM_V2".udt_report_run_result;
    v_ids      uuid[];
    v_n        integer;
    v_total    integer;
    v_code     text;
    v_bad      jsonb;
BEGIN
    ASSERT v_module IS NOT NULL AND v_other IS NOT NULL AND v_admin IS NOT NULL AND v_user IS NOT NULL,
        'seed data missing (run seed.sql first)';

    -- ---------------------------------------------------------------- create
    v_pub := "LATAM_V2".usp_report_create(v_module, v_admin, '  ZZ Public report ', '  ', true, 'invoices', v_def);
    ASSERT v_pub.name = 'ZZ Public report' AND v_pub.description IS NULL, 'create: name / description';
    ASSERT v_pub.report_type = 'INVOICES' AND v_pub.definition = v_def, 'create: type / definition';
    ASSERT v_pub.is_public AND v_pub.is_owner AND NOT v_pub.is_subscribed AND v_pub.last_viewed_at IS NULL, 'create: flags';
    ASSERT v_pub.created_by_name = (SELECT name FROM app_auth.users WHERE id = v_admin), 'create: creator name';

    v_priv := "LATAM_V2".usp_report_create(v_module, v_user, 'ZZ Private report', 'Only mine', false, 'INVOICE_HISTORY',
                                    '{"columns":["edit_date","field_event","old_value","new_value"]}');
    ASSERT NOT v_priv.is_public AND v_priv.report_type = 'INVOICE_HISTORY', 'create: private history report';

    BEGIN PERFORM "LATAM_V2".usp_report_create(v_module, v_user, '  ', NULL, false, 'INVOICES', v_def); ASSERT false, 'blank name accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_create(v_module, v_user, 'ZZ x', NULL, false, 'CHARTS', v_def); ASSERT false, 'unknown type accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_create(gen_random_uuid(), v_user, 'ZZ x', NULL, false, 'INVOICES', v_def); ASSERT false, 'unknown module accepted';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_create(v_module, v_user, 'zz PUBLIC REPORT', NULL, false, 'INVOICES', v_def); ASSERT false, 'duplicate name accepted';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    PERFORM "LATAM_V2".usp_report_create(v_other, v_user, 'ZZ Public report', NULL, true, 'INVOICES', v_def);   -- same name, other module

    -- invalid definitions (CA400)
    FOREACH v_bad IN ARRAY ARRAY[
        NULL::jsonb, '[]', '{"columns":[]}', '{"columns":["no_such_field"]}', '{"columns":["status","status"]}',
        '{"columns":["edit_date"]}',                                                            -- history field in an INVOICES report
        '{"columns":["status"],"show":"team"}',
        '{"columns":["status"],"filters":{"field":"status"}}',
        '{"columns":["status"],"filters":[{"field":"nope","operator":"equals","value":"x"}]}',
        '{"columns":["status"],"filters":[{"field":"status","operator":"less-than","value":"x"}]}',
        '{"columns":["status"],"filters":[{"field":"status","operator":"equals","value":" , "}]}',
        '{"columns":["status"],"filters":[{"field":"amount","operator":"greater-than","value":"ten"}]}',
        '{"columns":["status"],"filters":[{"field":"amount","operator":"greater-than","value":"1,2"}]}',
        '{"columns":["status"],"filters":[{"field":"reception_date","operator":"equals","value":"31/12/2026"}]}',
        '{"columns":["status"],"filters":[{"field":"credit_note","operator":"equals","value":"maybe"}]}',
        '{"columns":["status"],"range":"last-90-days"}',
        '{"columns":["status"],"dateField":"status","range":"last-90-days"}',
        '{"columns":["status"],"dateField":"reception_date","range":"next-decade"}',
        '{"columns":["status"],"dateField":"reception_date","range":"custom"}',
        '{"columns":["status"],"dateField":"reception_date","range":"custom","from":"2026-12-31","to":"2026-01-01"}',
        '{"columns":["status"],"groupBy":"nope"}', '{"columns":["status"],"sortBy":"nope"}',
        '{"columns":["status"],"sortBy":"status","sortDir":"up"}'
    ] LOOP
        BEGIN
            PERFORM "LATAM_V2".usp_report_create(v_module, v_user, 'ZZ bad', NULL, false, 'INVOICES', v_bad);
            ASSERT false, format('invalid definition accepted: %s', v_bad);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    END LOOP;

    -- ---------------------------------------------------------------- field catalog
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE group_name = 'history') = 0, 'fields: no history in INVOICES';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'invoice_history') WHERE group_name = 'history') = 7, 'fields: 7 history fields';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE field_key = 'reject_reason' AND group_name = 'app'), 'fields: GP column';
    ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_other, 'INVOICES') WHERE field_key = 'stage'), 'fields: GP column not in SJO';
    ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE field_key IN ('id', 'module_id', 'team_id')), 'fields: ids hidden';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES')) =
           (SELECT count(DISTINCT field_key) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES')), 'fields: unique keys';
    BEGIN PERFORM "LATAM_V2".usp_report_field_list(v_module, 'x'); ASSERT false, 'fields: bad type accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- ---------------------------------------------------------------- run: every app column runs
    SELECT count(*) INTO v_total FROM gpp.gpp_invoices i WHERE i.module_id = v_module;
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        jsonb_build_object('columns', (SELECT jsonb_agg(field_key) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES'))), 1, 5);
    ASSERT v_run.total_items = v_total AND jsonb_array_length(v_run.rows) = least(v_total, 5), 'run: all columns, paging';
    ASSERT v_run.groups IS NULL AND v_run.group_by IS NULL, 'run: no grouping';
    ASSERT v_run.columns->0->>'key' = 'invoice_code' AND v_run.columns->0->>'label' = 'Invoice ID', 'run: columns';

    -- filters
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND status = 'Pending';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","status"],"filters":[{"field":"status","operator":"equals","value":"pending"}]}', 1, 5000);
    ASSERT v_run.total_items = v_n AND NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_run.rows) r WHERE r->>'status' <> 'Pending'),
        'run: equals (case-insensitive)';
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND status IN ('Pending', 'Approved');
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["status"],"filters":[{"field":"status","operator":"equals","value":"Pending, Approved"}]}', 1, 10)).total_items = v_n, 'run: equals list';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["status"],"filters":[{"field":"status","operator":"not-equals","value":"Pending,Approved"}]}', 1, 10)).total_items = v_total - v_n, 'run: not-equals list';
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND amount > 1000;
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["amount"],"filters":[{"field":"amount","operator":"greater-than","value":"1000"}]}', 1, 10)).total_items = v_n, 'run: number filter';
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND reception_date BETWEEN '2026-01-01' AND '2026-06-30';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["reception_date"],"dateField":"reception_date","range":"custom","from":"2026-01-01","to":"2026-06-30"}', 1, 10)).total_items = v_n,
        'run: custom time frame';
    SELECT invoice_code INTO v_code FROM gpp.gpp_invoices WHERE module_id = v_module ORDER BY invoice_code LIMIT 1;
    IF v_code IS NOT NULL THEN
        v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', jsonb_build_object('columns', '["invoice_code"]'::jsonb,
            'filters', jsonb_build_array(jsonb_build_object('field', 'invoice_code', 'operator', 'contains', 'value', upper(substr(v_code, 2))))), 1, 10);
        ASSERT v_run.rows @> jsonb_build_array(jsonb_build_object('invoice_code', v_code)), 'run: contains';
        v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', jsonb_build_object('columns', '["invoice_code"]'::jsonb,
            'filters', jsonb_build_array(jsonb_build_object('field', 'invoice_code', 'operator', 'starts-with', 'value', substr(v_code, 2)))), 1, 10);
        ASSERT NOT v_run.rows @> jsonb_build_array(jsonb_build_object('invoice_code', v_code)), 'run: starts-with';
    END IF;
    -- user values are data, not SQL
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["status"],"filters":[{"field":"status","operator":"contains","value":"x''); DROP TABLE \"LATAM_V2\".reports; --"}]}', 1, 10);
    ASSERT v_run.total_items = 0 AND to_regclass('"LATAM_V2".reports') IS NOT NULL, 'run: value quoted';
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status\" FROM \"LATAM_V2\".reports --"]}', 1, 10);
        ASSERT false, 'run: unknown column key accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_def, 1, -1); ASSERT false, 'run: bad page size accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_def, 1, 5001); ASSERT false, 'run: page size 5001 accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- show = mine: invoices assigned to the user
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND assigned_user_id = v_user;
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"],"show":"mine"}', 1, 10)).total_items = v_n, 'run: show mine';

    -- grouping: counts of the whole result, rows ordered by group
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupBy":"status"}', 1, 5000);
    ASSERT v_run.group_by->>'key' = 'status' AND (SELECT sum((g->>'count')::int) FROM jsonb_array_elements(v_run.groups) g) = v_total,
        'run: group counts';
    ASSERT (SELECT bool_and(r ? 'status') FROM jsonb_array_elements(v_run.rows) r) IS NOT FALSE, 'run: group field in rows';
    ASSERT (SELECT array_agg(r->>'status' ORDER BY n) FROM jsonb_array_elements(v_run.rows) WITH ORDINALITY AS t(r, n))
         = (SELECT array_agg(r->>'status' ORDER BY r->>'status' NULLS LAST, n) FROM jsonb_array_elements(v_run.rows) WITH ORDINALITY AS t(r, n)),
        'run: rows ordered by group';

    -- sort
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code","amount"],"sortBy":"amount","sortDir":"desc"}', 1, 5000);
    ASSERT (SELECT bool_and(a >= b) FROM (SELECT (r->>'amount')::numeric a, lead((r->>'amount')::numeric) OVER (ORDER BY n) b
            FROM jsonb_array_elements(v_run.rows) WITH ORDINALITY AS t(r, n)) x WHERE b IS NOT NULL) IS NOT FALSE, 'run: sort desc';

    -- invoice history: a status change made here shows up
    IF v_code IS NOT NULL THEN
        UPDATE gpp.gpp_invoices SET status = CASE WHEN status = 'Rejected' THEN 'Pending' ELSE 'Rejected' END WHERE invoice_code = v_code;
        v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICE_HISTORY', jsonb_build_object(
            'columns', '["invoice_code","edit_date","field_event","old_value","new_value","edited_by"]'::jsonb,
            'filters', jsonb_build_array(jsonb_build_object('field', 'field_event', 'operator', 'equals', 'value', 'Status'),
                                         jsonb_build_object('field', 'invoice_code', 'operator', 'equals', 'value', v_code)),
            'dateField', 'edit_date', 'range', 'today'), 1, 10);
        ASSERT v_run.total_items >= 1 AND v_run.rows->0->>'field_event' = 'Status' AND v_run.rows->0->>'new_value' IS NOT NULL, 'run: history';
    END IF;

    -- ---------------------------------------------------------------- update / delete (creator only)
    v_r := "LATAM_V2".usp_report_update(v_module, v_pub.id, v_admin, 'ZZ Public report v2', 'Changed', false,
                                 '{"columns":["invoice_code","vendor_name"],"groupBy":"vendor_name"}');
    ASSERT v_r.name = 'ZZ Public report v2' AND NOT v_r.is_public AND v_r.definition->>'groupBy' = 'vendor_name'
        AND v_r.report_type = 'INVOICES', 'update';
    v_r := "LATAM_V2".usp_report_update(v_module, v_pub.id, v_admin, 'ZZ Public report', NULL, true, v_def);   -- back to public
    BEGIN PERFORM "LATAM_V2".usp_report_update(v_module, v_pub.id, v_user, 'ZZ mine now', NULL, true, v_def); ASSERT false, 'update by another user';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_update(v_module, v_priv.id, v_user, 'zz public REPORT', NULL, false, '{"columns":["edit_date"]}');
        ASSERT false, 'update to a used name';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_update(v_module, v_priv.id, v_user, 'ZZ Private report', NULL, false, '{"columns":["edit_date"],"show":"x"}');
        ASSERT false, 'update with a bad definition';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_update(v_module, v_priv.id, v_admin, 'x', NULL, false, v_def); ASSERT false, 'update of an invisible report';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    -- ---------------------------------------------------------------- list, visibility, filters (as before)
    INSERT INTO "LATAM_V2".reports (module_id, name, is_public, report_type, definition, created_by, created_at)
    VALUES (v_module, 'ZZ Old report', true, 'INVOICES', v_def, v_admin, now() - interval '60 days') RETURNING id INTO v_old;

    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_admin, 'ALL', 'ALL', 'ZZ', 1, 100);
    ASSERT v_pub.id = ANY (v_ids) AND v_old = ANY (v_ids) AND NOT v_priv.id = ANY (v_ids), 'admin list visibility';
    ASSERT (SELECT report_type FROM "LATAM_V2".usp_report_list(v_module, v_user, 'MINE', 'ALL', 'ZZ', 1, 100)) = 'INVOICE_HISTORY', 'list: report type';
    BEGIN PERFORM "LATAM_V2".usp_report_get(v_module, v_priv.id, v_admin); ASSERT false, 'private report readable by another user';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_get(v_other, v_pub.id, v_admin); ASSERT false, 'report found in another module';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_user, 'MINE', 'ALL', 'ZZ', 1, 100);
    ASSERT v_ids = ARRAY[v_priv.id], 'MINE filter';
    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_user, 'public', NULL, 'ZZ', 1, 100);
    ASSERT v_pub.id = ANY (v_ids) AND v_old = ANY (v_ids) AND NOT v_priv.id = ANY (v_ids), 'PUBLIC filter';

    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'RECENTLY_CREATED', 'ZZ', 1, 100);
    ASSERT NOT v_old = ANY (v_ids) AND v_pub.id = ANY (v_ids) AND v_priv.id = ANY (v_ids), 'RECENTLY_CREATED filter';

    SELECT count(*) INTO v_n FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'RECENTLY_VIEWED', 'ZZ', 1, 100);
    ASSERT v_n = 0, 'RECENTLY_VIEWED before any view';
    v_r := "LATAM_V2".usp_report_get(v_module, v_old, v_user);
    ASSERT v_r.last_viewed_at IS NOT NULL AND NOT v_r.is_owner AND v_r.definition = v_def, 'get: view recorded, definition';
    UPDATE "LATAM_V2".report_views SET viewed_at = now() - interval '1 hour' WHERE report_id = v_old AND user_id = v_user;
    PERFORM "LATAM_V2".usp_report_get(v_module, v_pub.id, v_user);
    v_r := "LATAM_V2".usp_report_get(v_module, v_pub.id, v_user);
    ASSERT (SELECT count(*) FROM "LATAM_V2".report_views WHERE report_id = v_pub.id AND user_id = v_user) = 1, 'one view row per user';
    SELECT array_agg(t.id ORDER BY t.ordinality) INTO v_ids
    FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'RECENTLY_VIEWED', 'ZZ', 1, 100) WITH ORDINALITY AS t;
    ASSERT v_ids = ARRAY[v_pub.id, v_old], 'RECENTLY_VIEWED: last viewed first';

    v_r := "LATAM_V2".usp_report_subscribe(v_module, v_pub.id, v_user, true);
    v_r := "LATAM_V2".usp_report_subscribe(v_module, v_pub.id, v_user, true);
    ASSERT v_r.is_subscribed, 'subscribe';
    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'SUBSCRIBED', NULL, 1, 100);
    ASSERT v_ids = ARRAY[v_pub.id], 'SUBSCRIBED filter';
    v_r := "LATAM_V2".usp_report_subscribe(v_module, v_pub.id, v_user, false);
    ASSERT NOT v_r.is_subscribed, 'unsubscribe';

    SELECT array_agg(id) INTO v_ids FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'ALL', 'only MINE', 1, 100);
    ASSERT v_ids = ARRAY[v_priv.id], 'search by description';
    ASSERT (SELECT max(total_items) = 3 AND max(total_pages) = 2 AND max(page) = 2
            FROM "LATAM_V2".usp_report_list(v_module, v_user, 'ALL', 'ALL', 'ZZ', 99, 2)), 'paging metadata, page clamped';
    BEGIN PERFORM "LATAM_V2".usp_report_list(v_module, v_user, 'OTHERS', 'ALL', NULL, 1, 10); ASSERT false, 'bad ownership accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- delete: creator only; views and subscriptions go with it
    PERFORM "LATAM_V2".usp_report_subscribe(v_module, v_pub.id, v_user, true);
    BEGIN PERFORM "LATAM_V2".usp_report_delete(v_module, v_pub.id, v_user); ASSERT false, 'delete by another user';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    ASSERT ("LATAM_V2".usp_report_delete(v_module, v_pub.id, v_admin)).rows_affected = 1, 'delete';
    ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_subscriptions WHERE report_id = v_pub.id)
       AND NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_views WHERE report_id = v_pub.id), 'delete cascades';
    BEGIN PERFORM "LATAM_V2".usp_report_delete(v_module, v_pub.id, v_admin); ASSERT false, 'deleted twice';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    -- every seeded / saved definition still runs
    FOR v_r IN SELECT ("LATAM_V2".ufn_report_row(r.module_id, r.id, r.created_by)).* FROM "LATAM_V2".reports r WHERE r.definition <> '{}'::jsonb LOOP
        PERFORM "LATAM_V2".usp_report_run((SELECT module_id FROM "LATAM_V2".reports WHERE id = v_r.id), v_admin, v_r.report_type, v_r.definition, 1, 10);
    END LOOP;

    RAISE NOTICE 'test_reports: all assertions passed';
END;
$$;

ROLLBACK;
