-- =====================================================================
-- Database tests for report builder v2 (H-PO-PD-001): PO kinds, filter logic, multi-value and relative-date filters,
-- ranges, 2-level grouping + date granularity, column summaries, run-time overrides, export (all rows), DateStyle,
-- folders + sharing, report entries (Malt rule). test_reports.sql covers the v1 behaviour.
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   PGCLIENTENCODING=UTF8 psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_report_builder_v2.sql
-- Needs seed.sql (users admin / GP, modules GP / sjo), the workflow reference data (GP teams) and the report reference data
-- (deploy_schema.sql after seed.sql), and at least two GP invoices.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_module  uuid := (SELECT id FROM app.app_modules WHERE slug = 'GP');
    v_other   uuid := (SELECT id FROM app.app_modules WHERE slug = 'sjo');
    v_app     uuid := (SELECT application_id FROM app.app_modules WHERE slug = 'GP');
    v_admin   uuid := (SELECT id FROM app_auth.users WHERE username = 'admin');
    v_user    uuid := (SELECT id FROM app_auth.users WHERE username = 'GP');
    v_nouser  uuid;
    v_inv1    uuid;
    v_inv2    uuid;
    v_run     "LATAM_V2".udt_report_run_result;
    v_r       "LATAM_V2".udt_report_result;
    v_rid     uuid;
    v_f       "LATAM_V2".udt_report_folder_result;
    v_n       integer;
    v_total   integer;
    v_sum     numeric;
    v_rg      record;
    v_bad     text;
    v_team    uuid;
    v_folder  uuid;
    v_entries "LATAM_V2".udt_report_entry_result[];
    v_ds      text;
BEGIN
    ASSERT v_module IS NOT NULL AND v_other IS NOT NULL AND v_admin IS NOT NULL AND v_user IS NOT NULL, 'seed data missing';
    SELECT id INTO v_inv1 FROM gpp.gpp_invoices WHERE module_id = v_module ORDER BY invoice_code LIMIT 1;
    SELECT id INTO v_inv2 FROM gpp.gpp_invoices WHERE module_id = v_module ORDER BY invoice_code DESC LIMIT 1;
    ASSERT v_inv1 IS NOT NULL AND v_inv2 IS NOT NULL AND v_inv1 <> v_inv2, 'needs at least two GP invoices';
    SELECT count(*) INTO v_total FROM gpp.gpp_invoices WHERE module_id = v_module;

    -- ---------------------------------------------------------------- ranges
    ASSERT ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-11')).d_from = '2026-12-07'
       AND ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-11')).d_to = '2026-12-13', 'range: this-week (Monday-Sunday)';
    ASSERT ("LATAM_V2".ufn_report_range('last-month', NULL, '2026-12-11')).d_from = '2026-11-01'
       AND ("LATAM_V2".ufn_report_range('last-month', NULL, '2026-12-11')).d_to = '2026-11-30', 'range: last-month';
    ASSERT ("LATAM_V2".ufn_report_range('this-quarter', NULL, '2026-12-11')).d_from = '2026-10-01'
       AND ("LATAM_V2".ufn_report_range('this-quarter', NULL, '2026-12-11')).d_to = '2026-12-31', 'range: this-quarter';
    ASSERT ("LATAM_V2".ufn_report_range('next-year', NULL, '2026-12-11')).d_from = '2027-01-01'
       AND ("LATAM_V2".ufn_report_range('next-year', NULL, '2026-12-11')).d_to = '2027-12-31', 'range: next-year';
    ASSERT ("LATAM_V2".ufn_report_range('current-and-previous-month', NULL, '2026-12-11')).d_from = '2026-11-01'
       AND ("LATAM_V2".ufn_report_range('current-and-previous-month', NULL, '2026-12-11')).d_to = '2026-12-31', 'range: current and previous month';
    ASSERT ("LATAM_V2".ufn_report_range('last-n-weeks', 2, '2026-12-11')).d_from = '2026-11-23'
       AND ("LATAM_V2".ufn_report_range('last-n-weeks', 2, '2026-12-11')).d_to = '2026-12-06', 'range: last-n-weeks';
    ASSERT ("LATAM_V2".ufn_report_range('next-n-months', 2, '2026-12-11')).d_from = '2027-01-01'
       AND ("LATAM_V2".ufn_report_range('next-n-months', 2, '2026-12-11')).d_to = '2027-02-28', 'range: next-n-months';
    ASSERT ("LATAM_V2".ufn_report_range('last-7-days', NULL, '2026-12-11')).d_from = '2026-12-05'
       AND ("LATAM_V2".ufn_report_range('last-7-days', NULL, '2026-12-11')).d_to = '2026-12-11', 'range: last-7-days';
    ASSERT ("LATAM_V2".ufn_report_range('next-30-days', NULL, '2026-12-11')).d_from = '2026-12-12'
       AND ("LATAM_V2".ufn_report_range('next-30-days', NULL, '2026-12-11')).d_to = '2027-01-10', 'range: next-30-days';
    ASSERT ("LATAM_V2".ufn_report_range('n-days-ago', 3, '2026-12-11')).d_from = '2026-12-08', 'range: n-days-ago';
    ASSERT ("LATAM_V2".ufn_report_range('all-time')).d_from IS NULL, 'range: all-time';
    BEGIN PERFORM "LATAM_V2".ufn_report_range('this-fiscal-decade'); ASSERT false, 'range: unknown unit accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".ufn_report_range('last-n-days'); ASSERT false, 'range: n missing accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_range_list()) >= 40
       AND EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_range_list() WHERE range_key = 'custom' AND needs_dates), 'range list';
    FOR v_rg IN SELECT range_key, needs_n, fixed_n FROM "LATAM_V2".usp_report_range_list() WHERE range_key NOT IN ('all-time', 'custom') LOOP
        ASSERT ("LATAM_V2".ufn_report_range(v_rg.range_key, CASE WHEN v_rg.needs_n THEN 3 ELSE v_rg.fixed_n END)).d_from IS NOT NULL,
            format('range list: %s does not resolve', v_rg.range_key);
    END LOOP;

    -- ---------------------------------------------------------------- field catalog (standard fields, GP stage, date fields)
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE field_key IN
            ('record_id', 'owner_name', 'owner_alias', 'created_by_name', 'created_by_alias', 'updated_by_name', 'updated_by_alias',
             'created_at', 'updated_at', 'stage')) = 10, 'fields: standard fields + GP stage';
    ASSERT (SELECT label FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE field_key = 'stage') = 'Stage'
       AND (SELECT label FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE field_key = 'team_name') <> 'Stage', 'fields: Stage is the workflow stage';
    ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_other, 'INVOICES') WHERE field_key = 'stage'), 'fields: no stage outside GP';
    FOR v_rg IN SELECT field_key FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE data_type IN ('date', 'datetime') LOOP
        PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            jsonb_build_object('columns', '["invoice_code"]'::jsonb, 'dateField', v_rg.field_key, 'range', 'this-year'), 1, 5);
    END LOOP;
    PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","record_id","owner_name","owner_alias","created_by_alias","stage","status"]}', 1, 5);

    -- ---------------------------------------------------------------- PO kinds
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'GP_PO_LINES') WHERE group_name = 'po') = 11, 'fields: PO line fields';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'GP_PO_IMPUTATION') WHERE group_name = 'imputation') = 14, 'fields: imputation fields';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_other, 'GP_PO_LINES')) = 0, 'fields: PO kinds only in GP';
    BEGIN PERFORM "LATAM_V2".usp_report_create(v_other, v_user, 'ZZ po sjo', NULL, false, 'GP_PO_LINES', '{"columns":["po_number"]}');
        ASSERT false, 'PO report in SJO accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    INSERT INTO gpp.gpp_po_numbers (invoice_id, po_number, po_count, po_status, created_by) VALUES
        (v_inv1, 'ZZPO-1', 10, 'Added',    v_user),
        (v_inv2, 'ZZPO-2', 5,  'Approved', v_user),
        (NULL,   'ZZPO-3', 7,  'Approved', v_admin);
    INSERT INTO gpp.gpp_po_imputations (invoice_id, description, asset_id, amount, imputation, linked_invoices, created_by) VALUES
        (v_inv1, 'ZZ imp A', 'A1', 100.50, 'X', 'inv A', v_user),
        (v_inv1, 'ZZ imp B', 'A2', 200.25, 'Y', 'inv A', v_user),
        (v_inv2, 'ZZ imp C', 'A3', 50.00,  'X', 'inv B', v_admin);
    BEGIN INSERT INTO gpp.gpp_po_numbers (po_number, po_status) VALUES ('ZZ bad', 'Charged'); ASSERT false, 'bad PO status accepted';
    EXCEPTION WHEN check_violation THEN NULL; END;

    v_r := "LATAM_V2".usp_report_create(v_module, v_user, 'ZZ PO report', NULL, false, 'gp_po_lines',
        '{"columns":["po_number","po_count","po_status","invoice_code","status","stage","vendor_name"],"sortBy":"po_number"}');
    ASSERT v_r.report_type = 'GP_PO_LINES', 'PO kind: created';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES',
        '{"columns":["po_number","po_count","po_status","invoice_code","status"],"filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}],"sortBy":"po_number"}', 1, 50);
    ASSERT v_run.total_items = 3 AND v_run.rows->0->>'po_number' = 'ZZPO-1' AND v_run.rows->0->>'invoice_code' IS NOT NULL
       AND v_run.rows->2->>'invoice_code' IS NULL, 'PO kind: lines with and without invoice';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES',
        '{"columns":["po_number"],"show":"mine","filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 50);
    ASSERT v_run.total_items = 2, 'PO kind: show mine = created by the user';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES',
        '{"columns":["po_number","po_count"],"filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}],"summaries":{"po_count":["sum","avg","min","max","count"]}}', 1, 50);
    ASSERT (v_run.grand_total->'summary'->'po_count'->>'sum')::numeric = 22 AND (v_run.grand_total->>'count')::int = 3
       AND (v_run.grand_total->'summary'->'po_count'->>'max')::numeric = 10 AND (v_run.grand_total->'summary'->'po_count'->>'count')::int = 3, 'PO kind: grand total summaries';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_IMPUTATION',
        '{"columns":["imp_description","imp_amount","imp_linked_invoices","invoice_code"],"filters":[{"field":"imp_description","operator":"starts-with","value":"ZZ imp"}],
          "groupings":[{"field":"imp_linked_invoices"}],"summaries":{"imp_amount":["sum"]}}', 1, 50);
    ASSERT v_run.total_items = 3 AND jsonb_array_length(v_run.group_headers) = 2
       AND (v_run.grand_total->'summary'->'imp_amount'->>'sum')::numeric = 350.75
       AND (v_run.group_headers->0->'summary'->'imp_amount'->>'sum')::numeric = 300.75 AND (v_run.group_headers->0->>'count')::int = 2, 'imputation kind: group + sum';

    -- ---------------------------------------------------------------- filter logic
    v_bad := '{"columns":["po_number"],"filters":[
        {"field":"po_number","operator":"equals","value":"ZZPO-1"},{"field":"po_number","operator":"equals","value":"ZZPO-2"},
        {"field":"po_status","operator":"equals","value":"Approved"}],"filterLogic":"%s"}';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', format(v_bad, '(1 OR 2) AND 3')::jsonb, 1, 10)).total_items = 1, 'logic: (1 OR 2) AND 3';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', format(v_bad, '1 or 2 or 3')::jsonb, 1, 10)).total_items >= 3, 'logic: or, any case';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', format(v_bad, '1 AND (2 OR 3)')::jsonb, 1, 10)).total_items = 0, 'logic: 1 AND (2 OR 3)';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', format(v_bad, '1 OR 2 OR NOT 3')::jsonb, 1, 10)).total_items >= 2, 'logic: NOT';
    FOREACH v_ds IN ARRAY ARRAY['1 AND', '1 AND 4', '(1 OR 2 AND 3', '1 OR 2', '1 2 3', 'AND 1', '1; DROP TABLE x', '1 AND 2 AND 3 )', '0 AND 1 AND 2 AND 3',
                                '1 AND 2 AND 3 OR', '()', '1 AND (2 3)', '1 XOR 2 AND 3', ''''] LOOP
        BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', format(v_bad, v_ds)::jsonb, 1, 10);
            ASSERT false, format('bad filter logic accepted: %s', v_ds);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    END LOOP;
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"],"filterLogic":"1"}', 1, 10);
        ASSERT false, 'logic without filters accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- ---------------------------------------------------------------- multi-value (list or comma string), relative dates
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES',
        '{"columns":["po_number"],"filters":[{"field":"po_number","operator":"equals","value":["ZZPO-1","zzpo-3"]}]}', 1, 10)).total_items = 2, 'multi-value: JSON list';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES',
        '{"columns":["po_number"],"filters":[{"field":"po_number","operator":"not-contains","value":["ZZPO-1","ZZPO-3"]},{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 1,
        'multi-value: not-contains list';
    FOREACH v_ds IN ARRAY ARRAY['TODAY', 'THIS_WEEK', 'THIS_MONTH', 'THIS_YEAR', 'LAST_N_DAYS:7', 'CURRENT_AND_PREVIOUS_MONTH', 'N_DAYS_AGO:0'] LOOP
        ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', jsonb_build_object('columns', '["po_number"]'::jsonb,
            'filters', jsonb_build_array(jsonb_build_object('field', 'po_created_at', 'operator', 'equals', 'value', v_ds),
                                         jsonb_build_object('field', 'po_number', 'operator', 'starts-with', 'value', 'ZZPO'))), 1, 10)).total_items = 3,
            format('relative date %s', v_ds);
    END LOOP;
    FOREACH v_ds IN ARRAY ARRAY['YESTERDAY', 'TOMORROW', 'NEXT_N_DAYS:7', 'LAST_WEEK', 'NEXT_MONTH', 'LAST_N_MONTHS:1'] LOOP
        ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', jsonb_build_object('columns', '["po_number"]'::jsonb,
            'filters', jsonb_build_array(jsonb_build_object('field', 'po_created_at', 'operator', 'equals', 'value', v_ds),
                                         jsonb_build_object('field', 'po_number', 'operator', 'starts-with', 'value', 'ZZPO'))), 1, 10)).total_items = 0,
            format('relative date %s matches nothing', v_ds);
    END LOOP;
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"filters":[
        {"field":"po_created_at","operator":"greater-or-equal","value":"THIS_MONTH"},{"field":"po_created_at","operator":"less-than","value":"NEXT_MONTH"},
        {"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 3, 'relative date: >= and <';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"filters":[
        {"field":"po_created_at","operator":"greater-than","value":"YESTERDAY"},{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 3,
        'relative date: greater-than';
    FOREACH v_ds IN ARRAY ARRAY['LAST_FISCAL_DECADE', 'THIS_FISCAL_MILLENNIUM', 'SOMETIME', 'LAST_N_DAYS:x', '2026-02-30', '2026/02/03', '03/02/2026'] LOOP
        BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', jsonb_build_object('columns', '["po_number"]'::jsonb,
                'filters', jsonb_build_array(jsonb_build_object('field', 'po_created_at', 'operator', 'equals', 'value', v_ds))), 1, 10);
            ASSERT false, format('bad date value accepted: %s', v_ds);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    END LOOP;
    -- time frame with the new ranges
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"dateField":"po_created_at","range":"this-month",
        "filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 3, 'time frame: this-month';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"dateField":"po_created_at","range":"last-n-days","rangeN":3,
        "filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 3, 'time frame: last-n-days';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"dateField":"po_created_at","range":"next-week",
        "filters":[{"field":"po_number","operator":"starts-with","value":"ZZPO"}]}', 1, 10)).total_items = 0, 'time frame: next-week';
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'GP_PO_LINES', '{"columns":["po_number"],"dateField":"po_created_at","range":"last-n-days"}', 1, 10);
        ASSERT false, 'last-n-days without rangeN accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- ---------------------------------------------------------------- groupings (2 levels), granularity, summaries, totals
    SELECT sum(amount) INTO v_sum FROM gpp.gpp_invoices WHERE module_id = v_module;
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","amount","status"],"groupings":[{"field":"status"},{"field":"currency_code","sort":"desc"}],
          "summaries":{"amount":["sum","avg","min","max","count"]}}', 1, 5000);
    ASSERT v_run.options->>'format' = 'summary' AND jsonb_array_length(v_run.groupings) = 2 AND v_run.total_items = v_total, 'group2: shape';
    ASSERT (SELECT sum((h->>'count')::int) FROM jsonb_array_elements(v_run.group_headers) h WHERE (h->>'level')::int = 1) = v_total
       AND (SELECT sum((h->>'count')::int) FROM jsonb_array_elements(v_run.group_headers) h WHERE (h->>'level')::int = 2) = v_total, 'group2: counts per level';
    ASSERT (v_run.grand_total->>'count')::int = v_total AND (v_run.grand_total->'summary'->'amount'->>'sum')::numeric = v_sum, 'group2: grand total';
    ASSERT (SELECT sum((h->'summary'->'amount'->>'sum')::numeric) FROM jsonb_array_elements(v_run.group_headers) h WHERE (h->>'level')::int = 1) = v_sum, 'group2: subtotals add up';
    ASSERT (SELECT bool_and(r ? '__g1' AND r ? '__g2') FROM jsonb_array_elements(v_run.rows) r), 'group2: rows carry their group values';
    ASSERT (SELECT bool_and(EXISTS (SELECT 1 FROM jsonb_array_elements(v_run.group_headers) h
                                    WHERE (h->>'level')::int = 2 AND h->'path' = jsonb_build_array(r->'__g1', r->'__g2')))
            FROM jsonb_array_elements(v_run.rows) r), 'group2: every row has its level 2 header';
    ASSERT (SELECT coalesce(bool_and(a >= b), true) FROM (
                SELECT h->'path'->>1 a, lead(h->'path'->>1) OVER (PARTITION BY h->'path'->>0 ORDER BY n) b
                FROM jsonb_array_elements(v_run.group_headers) WITH ORDINALITY t(h, n) WHERE (h->>'level')::int = 2) x WHERE b IS NOT NULL), 'group2: level 2 sorted desc';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","amount"],"groupings":[{"field":"status"}],"summaries":{"amount":["sum"]},"showDetails":false}', 1, 50);
    ASSERT jsonb_array_length(v_run.rows) = 0 AND v_run.total_items = v_total AND jsonb_array_length(v_run.group_headers) >= 1
       AND (v_run.options->>'showDetails')::boolean = false, 'hide details: no rows, headers kept';
    -- v1 groupBy still works, with a group list
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupBy":"status"}', 1, 5000);
    ASSERT v_run.group_by->>'key' = 'status' AND (SELECT sum((g->>'count')::int) FROM jsonb_array_elements(v_run.groups) g) = v_total
       AND v_run.groupings->0->>'key' = 'status', 'v1 groupBy runs as one grouping';
    -- date granularity
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"groupings":[{"field":"reception_date","granularity":"month","sort":"desc"}]}', 1, 5000);
    ASSERT (SELECT coalesce(bool_and(h->'path'->>0 ~ '^[0-9]{4}-[0-9]{2}$'), true) FROM jsonb_array_elements(v_run.group_headers) h WHERE h->'path'->>0 IS NOT NULL), 'granularity: month labels';
    ASSERT (SELECT array_agg(h->'path'->>0 ORDER BY n) FROM jsonb_array_elements(v_run.group_headers) WITH ORDINALITY t(h, n))
         = (SELECT array_agg(h->'path'->>0 ORDER BY h->'path'->>0 DESC, n) FROM jsonb_array_elements(v_run.group_headers) WITH ORDINALITY t(h, n)), 'granularity: sort desc';
    ASSERT (SELECT sum((h->>'count')::int) FROM jsonb_array_elements(v_run.group_headers) h) = v_total, 'granularity: counts';
    FOREACH v_ds IN ARRAY ARRAY['day', 'week', 'quarter', 'year'] LOOP
        PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', jsonb_build_object('columns', '["invoice_code"]'::jsonb,
            'groupings', jsonb_build_array(jsonb_build_object('field', 'created_at', 'granularity', v_ds))), 1, 5);
    END LOOP;
    -- invalid groupings / summaries / format / Round 2 keys
    FOREACH v_ds IN ARRAY ARRAY[
        '{"columns":["status"],"groupings":[{"field":"status"},{"field":"currency_code"},{"field":"vendor_name"}]}',
        '{"columns":["status"],"groupings":[{"field":"status"},{"field":"status"}]}',
        '{"columns":["status"],"groupings":[{"field":"nope"}]}',
        '{"columns":["status"],"groupings":[{"field":"status","sort":"up"}]}',
        '{"columns":["reception_date"],"groupings":[{"field":"reception_date","granularity":"hour"}]}',
        '{"columns":["status"],"summaries":{"status":["sum"]}}',
        '{"columns":["amount"],"summaries":{"amount":["median"]}}',
        '{"columns":["amount"],"summaries":{"credit_note":["count"]}}',
        '{"columns":["status"],"summaries":["sum"]}',
        '{"columns":["status"],"format":"matrix"}', '{"columns":["status"],"format":"pie"}',
        '{"columns":["status"],"chart":{"type":"bar"}}', '{"columns":["status"],"buckets":[{"x":1}]}', '{"columns":["status"],"crossFilters":[1]}',
        '{"columns":["status"],"formulas":[1]}', '{"columns":["status"],"rowLimit":10}',
        '{"columns":["status"],"showDetails":"yes"}'] LOOP
        BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_ds::jsonb, 1, 10);
            ASSERT false, format('invalid definition accepted: %s', v_ds);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    END LOOP;
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"],"format":"summary"}', 1, 10)).options->>'format' = 'summary', 'format: summary without grouping';

    -- ---------------------------------------------------------------- export = all rows
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code","status"]}', 1, 0);
    ASSERT jsonb_array_length(v_run.rows) = v_total AND v_run.total_pages = 1 AND v_run.page_size = 0, 'export: all rows, no paging';

    -- ---------------------------------------------------------------- run-time overrides (not saved)
    v_bad := '{"columns":["invoice_code","status"],"filters":[{"id":"st","field":"status","operator":"equals","value":"Pending"},
        {"id":"lk","field":"currency_code","operator":"equals","value":"ARS","unlocked":false}]}';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10)).total_items =
        (SELECT count(*) FROM gpp.gpp_invoices WHERE module_id = v_module AND status = 'Pending' AND currency_code = 'ARS'), 'override: baseline';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10, '{"filters":{"st":{"value":"Processed"}}}')).total_items =
        (SELECT count(*) FROM gpp.gpp_invoices WHERE module_id = v_module AND status = 'Processed' AND currency_code = 'ARS'), 'override: unlocked filter by id';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10, '{"filters":{"1":{"value":["Processed","Pending"]}}}')).total_items =
        (SELECT count(*) FROM gpp.gpp_invoices WHERE module_id = v_module AND status IN ('Processed', 'Pending') AND currency_code = 'ARS'), 'override: by position, list';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10, '{"filters":{"st":{"operator":"not-equals"}}}')).total_items =
        (SELECT count(*) FROM gpp.gpp_invoices WHERE module_id = v_module AND status <> 'Pending' AND currency_code = 'ARS'), 'override: operator';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10,
        '{"extraFilters":[{"field":"status","operator":"equals","value":"Pending"}],"filters":{"st":{"value":"Pending"}}}')).total_items >= 0, 'override: extra filter';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"]}', 1, 10,
        '{"dateField":"reception_date","range":"custom","from":"2000-01-01","to":"2000-01-02"}')).total_items = 0, 'override: time frame';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"]}', 1, 10,
        '{"groupings":[{"field":"status"}]}')).options->>'format' = 'summary', 'override: groupings ("Summarize information by")';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"],"groupBy":"status"}', 1, 10,
        '{"groupings":[]}')).group_by IS NULL, 'override: groupings cleared';
    ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["status"]}', 1, 10, '{"show":"mine"}')).total_items =
        (SELECT count(*) FROM gpp.gpp_invoices WHERE module_id = v_module AND assigned_user_id = v_user), 'override: show';
    FOREACH v_ds IN ARRAY ARRAY['{"filters":{"lk":{"value":"USD"}}}', '{"filters":{"zz":{"value":"x"}}}', '{"filters":[1]}', '[1]', '{"filters":{"st":"x"}}',
                                '{"extraFilters":{"a":1}}', '{"range":"nope","dateField":"created_at"}'] LOOP
        BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', v_bad::jsonb, 1, 10, v_ds::jsonb);
            ASSERT false, format('bad override accepted: %s', v_ds);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    END LOOP;
    ASSERT (SELECT definition FROM "LATAM_V2".reports WHERE name = 'ZZ PO report') =
        '{"columns":["po_number","po_count","po_status","invoice_code","status","stage","vendor_name"],"sortBy":"po_number"}'::jsonb,
        'override: the saved definition is unchanged';

    -- ---------------------------------------------------------------- DateStyle: ISO dates read the same under DMY / MDY / YMD
    FOREACH v_ds IN ARRAY ARRAY['ISO, DMY', 'ISO, MDY', 'ISO, YMD', 'SQL, DMY', 'German, DMY', 'Postgres, MDY'] LOOP
        PERFORM set_config('DateStyle', v_ds, true);
        SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND reception_date BETWEEN DATE '2026-01-02' AND DATE '2026-03-04';
        ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            '{"columns":["reception_date"],"dateField":"reception_date","range":"custom","from":"2026-01-02","to":"2026-03-04"}', 1, 10)).total_items = v_n,
            format('DateStyle %s: custom time frame', v_ds);
        SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND reception_date = DATE '2026-02-03';
        ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            '{"columns":["reception_date"],"filters":[{"field":"reception_date","operator":"equals","value":"2026-02-03"}]}', 1, 10)).total_items = v_n,
            format('DateStyle %s: date filter', v_ds);
        SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND reception_date >= DATE '2026-12-01';
        ASSERT ("LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            '{"columns":["reception_date"],"filters":[{"field":"reception_date","operator":"greater-or-equal","value":"2026-12-01"}]}', 1, 10)).total_items = v_n,
            format('DateStyle %s: day 01 / month 12', v_ds);
        BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            '{"columns":["reception_date"],"filters":[{"field":"reception_date","operator":"equals","value":"03/02/2026"}]}', 1, 10);
            ASSERT false, format('DateStyle %s: non-ISO date accepted', v_ds);
        EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
        v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
            '{"columns":["reception_date"],"groupings":[{"field":"reception_date","granularity":"month"}]}', 1, 10);
        ASSERT (SELECT coalesce(bool_and(h->'path'->>0 ~ '^[0-9]{4}-[0-9]{2}$'), true) FROM jsonb_array_elements(v_run.group_headers) h WHERE h->'path'->>0 IS NOT NULL),
            format('DateStyle %s: group labels are ISO', v_ds);
    END LOOP;
    PERFORM set_config('DateStyle', 'ISO, DMY', true);

    -- ---------------------------------------------------------------- folders + sharing
    INSERT INTO app_auth.users (username, email, name) VALUES ('zzrb_noteam', 'zzrb_noteam@example.test', 'ZZ No Team') RETURNING id INTO v_nouser;
    INSERT INTO app_auth.user_applications (user_id, application_id) VALUES (v_nouser, v_app), (v_user, v_app) ON CONFLICT DO NOTHING;
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_folder_list(v_module, v_nouser)) >= 1, 'folders: the app folder is visible to app users';
    ASSERT (SELECT bool_and(access = 'VIEW') FROM "LATAM_V2".usp_report_folder_list(v_module, v_nouser)), 'folders: View for app users';
    ASSERT (SELECT bool_and(access = 'EDIT') FROM "LATAM_V2".usp_report_folder_list(v_module, v_admin)), 'folders: Edit for Admin';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_folder_list(v_other, v_nouser)) = 0, 'folders: no access to an app the user does not have';
    v_f := "LATAM_V2".usp_report_folder_save(v_module, v_admin, '{"name":"ZZ Folder","description":"d","sortOrder":5,"shares":[{"type":"APP_USERS","access":"VIEW"}]}');
    v_folder := v_f.id;
    ASSERT v_f.name = 'ZZ Folder' AND v_f.access = 'EDIT' AND v_f.report_count = 0 AND jsonb_array_length(v_f.shares) = 1, 'folders: save';
    BEGIN PERFORM "LATAM_V2".usp_report_folder_save(v_module, v_user, '{"name":"ZZ nope"}'); ASSERT false, 'folder save by non-admin';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_folder_save(v_module, v_admin, '{"name":" zz folder "}'); ASSERT false, 'duplicate folder name';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_folder_save(v_module, v_admin, '{"name":""}'); ASSERT false, 'blank folder name';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_folder_save(v_module, v_admin, '{"name":"ZZ F2","shares":[{"type":"TEAM","access":"VIEW"}]}'); ASSERT false, 'bad share';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    v_r := "LATAM_V2".usp_report_create(v_module, v_admin, 'ZZ Folder report', NULL, false, 'INVOICES', '{"columns":["invoice_code","status"]}', v_folder);
    ASSERT v_r.folder_id = v_folder AND v_r.folder_name = 'ZZ Folder' AND v_r.can_edit AND NOT v_r.is_public, 'folder report: created';
    v_r := "LATAM_V2".usp_report_get(v_module, v_r.id, v_nouser);
    ASSERT v_r.name = 'ZZ Folder report' AND NOT v_r.can_edit AND NOT v_r.is_owner, 'folder report: visible to app users, not editable';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_list(v_module, v_nouser, 'ALL', 'ALL', 'ZZ Folder', 1, 10) WHERE NOT can_edit AND folder_id = v_folder), 'folder report: in the list';
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_list(v_module, v_nouser, 'ALL', 'ALL', NULL, 1, 100, v_folder)) = 1, 'folder filter in the list';
    ASSERT (SELECT report_count FROM "LATAM_V2".usp_report_folder_list(v_module, v_nouser) WHERE id = v_folder) = 1, 'folder: report count';
    BEGIN PERFORM "LATAM_V2".usp_report_update(v_module, v_r.id, v_nouser, 'x', NULL, false, '{"columns":["status"]}'); ASSERT false, 'update by viewer';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_delete(v_module, v_r.id, v_nouser); ASSERT false, 'delete by viewer';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_create(v_module, v_nouser, 'ZZ viewer report', NULL, false, 'INVOICES', '{"columns":["status"]}', v_folder);
        ASSERT false, 'create in a view-only folder';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_create(v_other, v_admin, 'ZZ wrong app', NULL, false, 'INVOICES', '{"columns":["status"]}', v_folder);
        ASSERT false, 'folder of another application';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_folder_delete(v_module, v_folder, v_admin); ASSERT false, 'delete of a folder with reports';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    -- an Edit share for one user
    v_f := "LATAM_V2".usp_report_folder_save(v_module, v_admin, jsonb_build_object('id', v_folder, 'name', 'ZZ Folder',
        'shares', jsonb_build_array(jsonb_build_object('type', 'APP_USERS', 'access', 'VIEW'),
                                    jsonb_build_object('type', 'USER', 'userId', v_nouser, 'access', 'EDIT'))));
    ASSERT jsonb_array_length(v_f.shares) = 2, 'folders: shares replaced';
    v_r := "LATAM_V2".usp_report_update(v_module, v_r.id, v_nouser, 'ZZ Folder report 2', 'by editor', false, '{"columns":["status"]}');
    ASSERT v_r.name = 'ZZ Folder report 2' AND v_r.can_edit AND v_r.folder_id = v_folder, 'folder editor may change the report';
    v_rid := v_r.id;
    PERFORM "LATAM_V2".usp_report_update(v_module, v_rid, v_nouser, 'ZZ Folder report 2', 'by editor', false, '{"columns":["status"]}', true, NULL);
    ASSERT (SELECT folder_id FROM "LATAM_V2".reports WHERE id = v_rid) IS NULL, 'report moved out of the folder';
    BEGIN PERFORM "LATAM_V2".usp_report_get(v_module, v_r.id, v_user); ASSERT false, 'a report outside a folder is not shared';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    v_r := "LATAM_V2".usp_report_update(v_module, v_rid, v_admin, 'ZZ Folder report 2', 'by editor', false, '{"columns":["status"]}', true, v_folder);
    ASSERT ("LATAM_V2".usp_report_delete(v_module, v_r.id, v_nouser)).rows_affected = 1, 'folder editor may delete';
    ASSERT ("LATAM_V2".usp_report_folder_delete(v_module, v_folder, v_admin)).rows_affected = 1, 'empty folder deleted';
    -- an Admin may change another user's visible report
    v_r := "LATAM_V2".usp_report_create(v_module, v_user, 'ZZ user public', NULL, true, 'INVOICES', '{"columns":["status"]}');
    v_r := "LATAM_V2".usp_report_update(v_module, v_r.id, v_admin, 'ZZ user public', 'admin edit', true, '{"columns":["status"]}');
    ASSERT v_r.description = 'admin edit' AND NOT v_r.is_owner AND v_r.can_edit, 'Admin may change a visible report';

    -- ---------------------------------------------------------------- report entries (F13, Malt rule)
    ASSERT (SELECT count(*) FROM "LATAM_V2".report_entry_options WHERE application_id = v_app) = 3, 'entries: GP has Invoice / PO / History';
    -- a user in no GP team sees only Invoice -> Internos
    SELECT array_agg(e) INTO v_entries FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e;
    ASSERT cardinality(v_entries) = 1 AND v_entries[1].entry_key = 'INVOICE' AND v_entries[1].report_name = 'Internos' AND v_entries[1].kind = 'REPORT',
        'entries: no team -> Invoice only';
    -- a member of a non-BU team (Reception) sees all three, standard reports
    SELECT id INTO v_team FROM app.teams WHERE name = 'GP Reception Team';
    ASSERT v_team IS NOT NULL, 'GP Reception Team missing (run deploy after seed)';
    INSERT INTO app.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_module, v_team, v_nouser, 'ZZ No Team', 'zzrb_noteam@example.test', 'zzrb_noteam');
    SELECT array_agg(e ORDER BY e.sort_order) INTO v_entries FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e;
    ASSERT cardinality(v_entries) = 3 AND v_entries[1].report_name = 'Internos' AND v_entries[2].report_name = 'PROVIMI PO with Linked Invoice'
       AND v_entries[3].report_name = 'Invoice History Report', 'entries: team member -> standard reports';
    ASSERT v_entries[1].report_id IS NOT DISTINCT FROM (SELECT r.id FROM "LATAM_V2".reports r WHERE r.module_id = v_module AND lower(r.name) = 'internos'),
        'entries: the report id when a report of that name exists, else NULL (name kept)';
    -- a BU team member who is not Malt: still standard
    SELECT id INTO v_team FROM app.teams WHERE name = 'GP BU Approver Team';
    ASSERT v_team IS NOT NULL, 'GP BU Approver Team missing';
    INSERT INTO app.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_module, v_team, v_nouser, 'ZZ No Team', 'zzrb_noteam@example.test', 'zzrb_noteam');
    ASSERT ARRAY(SELECT e.report_name FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e ORDER BY sort_order) =
        ARRAY['Internos', 'PROVIMI PO with Linked Invoice', 'Invoice History Report'], 'entries: BU but not Malt -> standard';
    ASSERT "LATAM_V2".ufn_report_user_groups(v_app, v_nouser) = ARRAY['BU', 'HAS_TEAM'], 'entries: groups of the user';
    -- Malt user (explicit rule) AND BU -> Boortmalt reports
    INSERT INTO "LATAM_V2".report_user_group_rules (group_id, rule_kind, user_id)
    SELECT g.id, 'USER', v_nouser FROM "LATAM_V2".report_user_groups g WHERE g.application_id = v_app AND g.code = 'MALT';
    ASSERT ARRAY(SELECT e.report_name FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e ORDER BY sort_order) =
        ARRAY['Invoice Processing (BU Boortmalt)', 'PO Report (BU Boortmalt)', 'Invoice History Report'], 'entries: Malt + BU -> Boortmalt Invoice and PO';
    -- Malt but not BU -> standard
    DELETE FROM app.app_team_members WHERE user_id = v_nouser AND team_id = v_team;
    ASSERT ARRAY(SELECT e.report_name FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e ORDER BY sort_order) =
        ARRAY['Internos', 'PROVIMI PO with Linked Invoice', 'Invoice History Report'], 'entries: Malt without BU -> standard';
    -- an existing, visible report is found by name
    DELETE FROM "LATAM_V2".reports WHERE module_id = v_module AND lower(name) = 'internos';   -- may exist on a database where the reports were created (rolled back)
    PERFORM "LATAM_V2".usp_report_create(v_module, v_admin, 'Internos', NULL, true, 'INVOICES', '{"columns":["invoice_code"]}');
    ASSERT (SELECT e.report_id FROM "LATAM_V2".usp_report_entry_list(v_module, v_nouser) e WHERE e.entry_key = 'INVOICE') =
           (SELECT id FROM "LATAM_V2".reports WHERE module_id = v_module AND name = 'Internos'), 'entries: report found by name';
    -- ROSPBU / SJO: the folder list
    INSERT INTO app_auth.user_applications (user_id, application_id) SELECT v_nouser, application_id FROM app.app_modules WHERE id = v_other
    ON CONFLICT DO NOTHING;
    SELECT array_agg(e) INTO v_entries FROM "LATAM_V2".usp_report_entry_list(v_other, v_nouser) e;
    ASSERT cardinality(v_entries) = 1 AND v_entries[1].kind = 'FOLDER' AND v_entries[1].folder_id IS NOT NULL, 'entries: SJO lists its folder';
    BEGIN PERFORM "LATAM_V2".usp_report_entry_list(gen_random_uuid(), v_user); ASSERT false, 'entries: unknown module';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    -- ---------------------------------------------------------------- old (v1) definitions still run
    PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","status"],"filters":[{"field":"status","operator":"equals","value":"Pending,Approved"}],"show":"all","dateField":"reception_date","range":"last-90-days","groupBy":"status","sortBy":"invoice_code","sortDir":"desc"}', 1, 10);

    RAISE NOTICE 'test_report_builder_v2: all assertions passed';
END;
$$;

ROLLBACK;
