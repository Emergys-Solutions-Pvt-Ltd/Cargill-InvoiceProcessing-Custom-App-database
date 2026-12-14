-- =====================================================================
-- Database tests for the Salesforce run-page options (H-PO-PD-003): fiscal ranges, week start per language, range list,
-- groupable fields (usp_report_options), settings, run-time placeholder filters, new date granularities.
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   PGCLIENTENCODING=UTF8 psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_report_options.sql
-- Needs seed.sql (users admin / GP, module GP) and the report reference data (deploy_schema.sql after seed.sql).
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_module  uuid := (SELECT id FROM app.app_modules WHERE slug = 'GP');
    v_admin   uuid := (SELECT id FROM app_auth.users WHERE username = 'admin');
    v_user    uuid := (SELECT id FROM app_auth.users WHERE username = 'GP');
    v_o       "LATAM_V2".udt_report_options_result;
    v_run     "LATAM_V2".udt_report_run_result;
    v_s       "LATAM_V2".udt_report_setting_result;
    v_rg      record;
    v_n       integer;
BEGIN
    ASSERT v_module IS NOT NULL AND v_admin IS NOT NULL AND v_user IS NOT NULL, 'seed data missing';

    -- ---------------------------------------------------------------- fiscal ranges (fiscal year starting in April)
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13', 1, 4)).d_from = '2026-04-01'
       AND ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13', 1, 4)).d_to = '2027-03-31', 'fiscal: this-fiscal-year (April start)';
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-02-10', 1, 4)).d_from = '2025-04-01', 'fiscal: before the start month = previous calendar year';
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13', 1, 1)).d_from = '2026-01-01'
       AND ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13', 1, 1)).d_to = '2026-12-31', 'fiscal: January start = calendar year';
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-quarter', NULL, '2026-12-13', 1, 4)).d_from = '2026-10-01'
       AND ("LATAM_V2".ufn_report_range('this-fiscal-quarter', NULL, '2026-12-13', 1, 4)).d_to = '2026-12-31', 'fiscal: this-fiscal-quarter';
    ASSERT ("LATAM_V2".ufn_report_range('last-fiscal-quarter', NULL, '2026-12-13', 1, 4)).d_from = '2026-07-01', 'fiscal: last-fiscal-quarter';
    ASSERT ("LATAM_V2".ufn_report_range('next-fiscal-year', NULL, '2026-12-13', 1, 4)).d_from = '2027-04-01', 'fiscal: next-fiscal-year';
    ASSERT ("LATAM_V2".ufn_report_range('n-fiscal-years-ago', 2, '2026-12-13', 1, 4)).d_from = '2024-04-01'
       AND ("LATAM_V2".ufn_report_range('n-fiscal-years-ago', 2, '2026-12-13', 1, 4)).d_to = '2025-03-31', 'fiscal: Previous 2 FY';
    ASSERT ("LATAM_V2".ufn_report_range('current-and-previous-fiscal-year', NULL, '2026-12-13', 1, 4)).d_from = '2025-04-01'
       AND ("LATAM_V2".ufn_report_range('current-and-previous-fiscal-year', NULL, '2026-12-13', 1, 4)).d_to = '2027-03-31', 'fiscal: current and previous FY';
    ASSERT ("LATAM_V2".ufn_report_range('current-and-next-fiscal-quarter', NULL, '2026-12-13', 1, 4)).d_to = '2027-03-31', 'fiscal: current and next FQ';
    ASSERT ("LATAM_V2".ufn_report_range('last-n-fiscal-quarters', 2, '2026-12-13', 1, 4)).d_from = '2026-04-01'
       AND ("LATAM_V2".ufn_report_range('last-n-fiscal-quarters', 2, '2026-12-13', 1, 4)).d_to = '2026-09-30', 'fiscal: last-n-fiscal-quarters';
    ASSERT ("LATAM_V2".ufn_report_range('next-n-fiscal-years', 1, '2026-12-13', 1, 4)).d_from = '2027-04-01', 'fiscal: next-n-fiscal-years';
    ASSERT ("LATAM_V2".ufn_report_range('n-quarters-ago', 1, '2026-12-13', 1)).d_from = '2026-07-01', 'range: n-quarters-ago';
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13')).d_from = '2026-01-01', 'fiscal: default setting is January';

    -- ---------------------------------------------------------------- week start (Sunday / Monday)
    ASSERT ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-13', 0)).d_from = '2026-12-13'
       AND ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-13', 0)).d_to = '2026-12-19', 'week: Sunday start (13 Dec 2026 is a Sunday)';
    ASSERT ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-13', 1)).d_from = '2026-12-07'
       AND ("LATAM_V2".ufn_report_range('this-week', NULL, '2026-12-13', 1)).d_to = '2026-12-13', 'week: Monday start';
    ASSERT ("LATAM_V2".ufn_report_range('last-week', NULL, '2026-12-16', 0)).d_from = '2026-12-06', 'week: last-week, Sunday start';
    ASSERT ("LATAM_V2".ufn_report_range('last-n-weeks', 2, '2026-12-16', 0)).d_from = '2026-11-29', 'week: last-n-weeks, Sunday start';

    -- ---------------------------------------------------------------- week start by the user's language
    ASSERT "LATAM_V2".ufn_report_user_week_start(NULL) = 1, 'week start: no user = default (Monday)';
    UPDATE app_auth.users SET preferences = coalesce(preferences, '{}'::jsonb) - 'language' WHERE id = v_user;   -- local data may already hold a language
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 1, 'week start: no language = default';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'en') WHERE id = v_user;
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 0, 'week start: en = Sunday';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'en-US') WHERE id = v_user;
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 0, 'week start: en-US = Sunday';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'es') WHERE id = v_user;
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 1, 'week start: es = Monday';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'xx') WHERE id = v_user;
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 1, 'week start: unknown language = default';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'en') WHERE id = v_user;
    v_o := "LATAM_V2".usp_report_options(v_module, v_user, 'INVOICES');
    ASSERT v_o.week_start = 0, 'options: week start follows the user language';
    ASSERT (SELECT (e->>'from') IS NOT NULL AND extract(dow FROM (e->>'from')::date) = 0
            FROM jsonb_array_elements(v_o.ranges) e WHERE e->>'key' = 'this-week'), 'options: week range starts on Sunday for an en user';
    -- a relative filter value follows the same week start
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"filters":[{"field":"created_at","operator":"equals","value":"THIS_WEEK"}]}', 1, 5);
    ASSERT v_run.total_items >= 0, 'week: relative filter runs';
    UPDATE app_auth.users SET preferences = '{}'::jsonb WHERE id = v_user;

    -- ---------------------------------------------------------------- range list
    SELECT count(*) INTO v_n FROM "LATAM_V2".usp_report_range_list();
    ASSERT v_n >= 60, 'range list: Salesforce list incl. fiscal ranges';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_range_list() WHERE range_key = 'this-fiscal-year' AND label = 'Current FY' AND group_name = 'Fiscal Year'
                   AND d_from = date_trunc('year', current_date)::date), 'range list: Current FY';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_range_list() WHERE range_key = 'n-fiscal-years-ago' AND fixed_n = 2 AND label = 'Previous 2 FY'), 'range list: Previous 2 FY preset';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_range_list() WHERE range_key = 'custom' AND needs_dates AND d_from IS NULL), 'range list: custom';
    ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_range_list() WHERE range_key = 'last-n-fiscal-quarters' AND needs_n), 'range list: last N FQ';
    FOR v_rg IN SELECT * FROM "LATAM_V2".usp_report_range_list(v_user) WHERE range_key NOT IN ('all-time', 'custom') LOOP
        ASSERT ("LATAM_V2".ufn_report_range(v_rg.range_key, CASE WHEN v_rg.needs_n THEN 3 ELSE v_rg.fixed_n END, current_date, 1, 1)).d_from IS NOT NULL,
            'range list: every key resolves: ' || v_rg.range_key;
    END LOOP;
    BEGIN PERFORM "LATAM_V2".ufn_report_range('this-fiscal-decade'); ASSERT false, 'unknown fiscal range accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".ufn_report_range('n-fiscal-years-ago'); ASSERT false, 'n missing accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- ---------------------------------------------------------------- relative filter values: fiscal tokens
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"filters":[{"field":"created_at","operator":"greater-or-equal","value":"THIS_FISCAL_YEAR"}]}', 1, 5);
    ASSERT v_run.total_items >= 0, 'filter: THIS_FISCAL_YEAR';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"filters":[{"field":"created_at","operator":"equals","value":"N_FISCAL_YEARS_AGO:2"}]}', 1, 5);
    ASSERT v_run.total_items >= 0, 'filter: N_FISCAL_YEARS_AGO:2';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"dateField":"created_at","range":"last-n-fiscal-quarters","rangeN":2}', 1, 5);
    ASSERT v_run.total_items >= 0, 'time frame: last-n-fiscal-quarters';

    -- ---------------------------------------------------------------- options: date fields, show, groupable, summaries
    v_o := "LATAM_V2".usp_report_options(v_module, v_user, 'INVOICES');
    ASSERT v_o.report_type = 'INVOICES' AND v_o.fiscal_year_start_month = 1, 'options: kind and fiscal start';
    ASSERT (SELECT bool_and(e->>'type' IN ('date', 'datetime')) FROM jsonb_array_elements(v_o.date_fields) e)
       AND (SELECT count(*) FROM jsonb_array_elements(v_o.date_fields) e) = (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_module, 'INVOICES') WHERE data_type IN ('date', 'datetime')),
        'options: every date / datetime field';
    ASSERT v_o.show_options = '[{"key":"all","label":"All GP invoice"},{"key":"mine","label":"My GP invoice"}]'::jsonb, 'options: Show labels (invoices)';
    ASSERT ("LATAM_V2".usp_report_options(v_module, v_user, 'INVOICE_HISTORY')).show_options->0->>'label' = 'All GP invoice history', 'options: Show labels (history)';
    ASSERT ("LATAM_V2".usp_report_options(v_module, v_user, 'GP_PO_LINES')).show_options->1->>'label' = 'My GP PO', 'options: Show labels (PO)';
    ASSERT ("LATAM_V2".usp_report_options(v_module, v_user, 'gp_po_imputation')).show_options->1->>'label' = 'My GP PO imputation', 'options: Show labels (imputation)';
    ASSERT NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.group_fields) e WHERE e->>'type' = 'number'), 'options: no number field is groupable';
    ASSERT NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.group_fields) e WHERE e->>'key' IN ('observation', 'reject_observation', 'notes')), 'options: no long text field is groupable';
    ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.group_fields) e WHERE e->>'key' = 'status' AND e->'granularities' IS NULL), 'options: text field groupable, no granularity';
    ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.group_fields) e WHERE e->>'key' = 'is_boortmal_invoice'), 'options: checkbox groupable';
    ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.group_fields) e WHERE e->>'key' = 'created_at' AND jsonb_array_length(e->'granularities') >= 10), 'options: date field with granularities';
    ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_o.summary_fields) e WHERE e->>'key' = 'amount'), 'options: amount can be summarized';
    -- every groupable field can really be used as a group field
    FOR v_rg IN SELECT e->>'key' AS k FROM jsonb_array_elements(v_o.group_fields) e LOOP
        PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code'),
            'groupings', jsonb_build_array(jsonb_build_object('field', v_rg.k))), 1, 5);
    END LOOP;
    ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(("LATAM_V2".usp_report_options(v_module, v_user, 'GP_PO_IMPUTATION')).group_fields) e WHERE e->>'key' = 'imp_linked_invoices'),
        'options: imputation report can be grouped by linked invoices';
    BEGIN PERFORM "LATAM_V2".usp_report_options(v_module, v_user, 'NOPE'); ASSERT false, 'options: bad type';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_options(gen_random_uuid(), v_user, 'INVOICES'); ASSERT false, 'options: unknown module';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_options((SELECT id FROM app.app_modules WHERE slug = 'sjo'), v_user, 'GP_PO_LINES'); -- PO kinds exist for GP only
        ASSERT jsonb_array_length(("LATAM_V2".usp_report_options((SELECT id FROM app.app_modules WHERE slug = 'sjo'), v_user, 'GP_PO_LINES')).group_fields) = 0, 'options: no PO fields outside GP';
    END;

    -- ---------------------------------------------------------------- date granularities
    PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"fiscal-year"},{"field":"updated_at","granularity":"fiscal-quarter"}]}'::jsonb, 1, 5);
    FOR v_rg IN SELECT g FROM unnest(ARRAY['day', 'week', 'month', 'calendar-month', 'quarter', 'calendar-quarter', 'year', 'fiscal-quarter', 'fiscal-year', 'day-of-week', 'day-of-month']) g LOOP
        v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code'),
            'groupings', jsonb_build_array(jsonb_build_object('field', 'created_at', 'granularity', v_rg.g))), 1, 50);
        ASSERT jsonb_array_length(v_run.group_headers) >= 1, 'granularity ' || v_rg.g || ': group headers';
        ASSERT v_run.groupings->0->>'granularity' = v_rg.g, 'granularity ' || v_rg.g || ': echoed';
    END LOOP;
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"fiscal-year"}]}', 1, 50);
    ASSERT (v_run.group_headers->0->'path'->>0) ~ '^FY[0-9]{4}$', 'granularity fiscal-year: label FYyyyy';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"fiscal-quarter"}]}', 1, 50);
    ASSERT (v_run.group_headers->0->'path'->>0) ~ '^FY[0-9]{4} Q[1-4]$', 'granularity fiscal-quarter: label FYyyyy Qn';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"calendar-month"}]}', 1, 50);
    ASSERT (v_run.group_headers->0->'path'->>0)::integer BETWEEN 1 AND 12, 'granularity calendar-month: 1-12';
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"decade"}]}', 1, 5);
        ASSERT false, 'bad granularity accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

    -- ---------------------------------------------------------------- run-time placeholder filters (masked values of converted reports)
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module;
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code","cuit"],"filters":[{"id":"f1","field":"cuit","operator":"equals","value":"","unlocked":true},{"id":"f2","field":"second_invoice_number","operator":"equals","value":"","unlocked":true}],"filterLogic":"1 AND 2"}', 1, 5);
    ASSERT v_run.total_items = v_n, 'placeholder: empty unlocked filters are skipped';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"filters":[{"id":"f1","field":"cuit","operator":"equals","value":"","unlocked":true}]}', 1, 5,
        '{"filters":{"f1":{"value":"00000000000"}}}');
    ASSERT v_run.total_items = 0, 'placeholder: an override gives it its value';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES',
        '{"columns":["invoice_code"],"filters":[{"id":"f1","field":"cuit","operator":"equals","value":"","unlocked":true},{"id":"f2","field":"status","operator":"equals","value":"Zzz nothing"}],"filterLogic":"1 OR 2"}', 1, 5);
    ASSERT v_run.total_items = v_n, 'placeholder: counts as true in the filter logic';
    BEGIN PERFORM "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"filters":[{"field":"cuit","operator":"equals","value":""}]}', 1, 5);
        ASSERT false, 'a locked empty filter was accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"filters":[{"field":"vendor_name","operator":"is-empty","value":""}]}', 1, 5);
    ASSERT v_run.total_items >= 0, 'is-empty needs no value';

    -- ---------------------------------------------------------------- settings
    ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_setting_list()) >= 4, 'settings: list';
    ASSERT (SELECT value FROM "LATAM_V2".usp_report_setting_list() WHERE key = 'fiscal_year_start_month') = '1', 'settings: fiscal default January';
    v_s := "LATAM_V2".usp_report_setting_save(v_admin, 'fiscal_year_start_month', '4');
    ASSERT v_s.value = '4', 'settings: saved';
    ASSERT ("LATAM_V2".ufn_report_range('this-fiscal-year', NULL, '2026-12-13', 1)).d_from = '2026-04-01', 'settings: the fiscal range follows the setting';
    ASSERT ("LATAM_V2".usp_report_options(v_module, v_user, 'INVOICES')).fiscal_year_start_month = 4, 'settings: options show the setting';
    v_run := "LATAM_V2".usp_report_run(v_module, v_user, 'INVOICES', '{"columns":["invoice_code"],"groupings":[{"field":"created_at","granularity":"fiscal-year"}]}', 1, 50);
    ASSERT v_run.total_items = v_n, 'settings: grouping by fiscal year with April start runs';
    v_s := "LATAM_V2".usp_report_setting_save(v_admin, 'week_start.pt', '0');
    ASSERT v_s.key = 'week_start.pt' AND v_s.value = '0', 'settings: a week start for a new language';
    UPDATE app_auth.users SET preferences = jsonb_build_object('language', 'pt') WHERE id = v_user;
    ASSERT "LATAM_V2".ufn_report_user_week_start(v_user) = 0, 'settings: new language week start used';
    UPDATE app_auth.users SET preferences = '{}'::jsonb WHERE id = v_user;
    BEGIN PERFORM "LATAM_V2".usp_report_setting_save(v_user, 'fiscal_year_start_month', '2'); ASSERT false, 'non-admin saved a setting';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_setting_save(v_admin, 'fiscal_year_start_month', '13'); ASSERT false, 'month 13';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_setting_save(v_admin, 'default_week_start', '7'); ASSERT false, 'week start 7';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_setting_save(v_admin, 'nope', '1'); ASSERT false, 'unknown setting';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_report_setting_save(v_admin, 'week_start.xx', 'abc'); ASSERT false, 'non numeric';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;

-- ---------------------------------------------------------------- ROSPBU kinds (H-PO-PD-004)
    DECLARE
        v_ros   uuid := (SELECT id FROM app.app_modules WHERE slug = 'rospbu');
        v_ro    "LATAM_V2".udt_report_options_result;
        v_rrun  "LATAM_V2".udt_report_run_result;
        v_rapp  uuid := (SELECT application_id FROM app.app_modules WHERE slug = 'rospbu');
    BEGIN
        ASSERT v_ros IS NOT NULL, 'rospbu module missing';
        v_ro := "LATAM_V2".usp_report_options(v_ros, v_user, 'INVOICES');
        ASSERT v_ro.show_options = '[{"key":"all","label":"All ROSPBU invoice"},{"key":"mine","label":"My ROSPBU invoice"}]'::jsonb, 'rospbu: Show labels';
        ASSERT ("LATAM_V2".usp_report_options(v_ros, v_user, 'INVOICE_HISTORY')).show_options->0->>'label' = 'All ROSPBU invoice history', 'rospbu: Show labels (history)';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.date_fields) e WHERE e->>'key' = 'invoice_date')
           AND EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.date_fields) e WHERE e->>'key' = 'reception_date'), 'rospbu: date fields (Fecha de la factura / de recibido)';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.group_fields) e WHERE e->>'key' = 'country_id')
           AND EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.group_fields) e WHERE e->>'key' = 'business_unit_id')
           AND EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.group_fields) e WHERE e->>'key' = 'erp_system_id'), 'rospbu: country / BU / ERP groupable';
        ASSERT NOT EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.group_fields) e WHERE e->>'key' IN ('general_comment', 'np', 'amount')), 'rospbu: long text and numbers are not groupable';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_ro.summary_fields) e WHERE e->>'key' = 'amount'), 'rospbu: amount can be summed';
        FOR v_rg IN SELECT e->>'key' AS k FROM jsonb_array_elements(v_ro.group_fields) e LOOP
            PERFORM "LATAM_V2".usp_report_run(v_ros, v_admin, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code'),
                'groupings', jsonb_build_array(jsonb_build_object('field', v_rg.k))), 1, 5);
        END LOOP;
        v_rrun := "LATAM_V2".usp_report_run(v_ros, v_admin, 'INVOICES',
            '{"columns":["invoice_code","country_id","amount"],"groupings":[{"field":"country_id"}],"summaries":{"amount":["sum"]},"filters":[{"field":"country_id","operator":"equals","value":"Zzz nowhere"}],"dateField":"invoice_date","range":"this-fiscal-year"}', 1, 5);
        ASSERT v_rrun.total_items = 0, 'rospbu: country filter by name runs';
        v_rrun := "LATAM_V2".usp_report_run(v_ros, v_admin, 'INVOICES',
            '{"columns":["invoice_code","amount"],"summaries":{"amount":["sum","avg"]},"dateField":"created_at","range":"this-week"}', 1, 5);
        ASSERT v_rrun.grand_total IS NOT NULL, 'rospbu: Sum summary';
        PERFORM "LATAM_V2".usp_report_run(v_ros, v_admin, 'INVOICE_HISTORY',
            '{"columns":["invoice_code","edit_date","field_event","old_value","new_value"],"filters":[{"field":"field_event","operator":"equals","value":"Status"}],"dateField":"edit_date","range":"last-n-days","rangeN":30}', 1, 5);
        -- folders: the Salesforce folder + the default one; the REPORTS entry lists the Salesforce folder
        ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_rapp AND lower(name) = 'rospbu invoice reports')
           AND EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_rapp AND lower(name) = 'rospbu reports'), 'rospbu: both folders';
        ASSERT (SELECT e.kind FROM "LATAM_V2".usp_report_entry_list(v_ros, v_admin) e WHERE e.entry_key = 'REPORTS') = 'FOLDER'
           AND (SELECT e.folder_id FROM "LATAM_V2".usp_report_entry_list(v_ros, v_admin) e WHERE e.entry_key = 'REPORTS')
             = (SELECT f.id FROM "LATAM_V2".report_folders f WHERE f.application_id = v_rapp AND lower(f.name) = 'rospbu invoice reports'), 'rospbu: the entry lists the Salesforce folder';
        ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".report_folder_shares s JOIN "LATAM_V2".report_folders f ON f.id = s.folder_id
                       WHERE f.application_id = v_rapp AND lower(f.name) = 'rospbu invoice reports' AND s.subject_type = 'APP_USERS' AND s.access = 'VIEW'), 'rospbu: folder viewable by all ROSPBU users';
        -- H-PO-PD-005: the added invoice columns, the history editor alias, Sum over a yes / no column
        ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_ros, 'invoices') WHERE field_key IN
                ('urgent', 'coding_user_id', 'bu_user_id', 'user_id', 'approver_id', 'client_email', 'ab_number', 'cuit_ab_number', 'record_type',
                 'exception_category', 'is_exception', 'reject_reason', 'exempt_amount', 'invoice_id_formula')) = 14, 'rospbu: added columns in the catalog';
        ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_ros, 'invoice_history') WHERE field_key = 'edited_by_alias'), 'rospbu: edited_by_alias';
        ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".usp_report_field_list(v_ros, 'invoices') WHERE field_key = 'edited_by_alias'), 'rospbu: edited_by_alias only in history';
        PERFORM "LATAM_V2".usp_report_run(v_ros, v_admin, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code', 'urgent', 'coding_user_id', 'invoice_id_formula'),
                'summaries', jsonb_build_object('urgent', jsonb_build_array('sum'))), 1, 10);
    END;

-- ---------------------------------------------------------------- SJO kinds (H-PO-PD-006)
    DECLARE
        v_sjo   uuid := (SELECT id FROM app.app_modules WHERE slug = 'sjo');
        v_so    "LATAM_V2".udt_report_options_result;
        v_sapp  uuid := (SELECT application_id FROM app.app_modules WHERE slug = 'sjo');
    BEGIN
        ASSERT v_sjo IS NOT NULL, 'sjo module missing';
        v_so := "LATAM_V2".usp_report_options(v_sjo, v_user, 'INVOICES');
        ASSERT v_so.show_options->0->>'label' = 'All SJO invoice', 'sjo: Show labels';
        ASSERT ("LATAM_V2".usp_report_options(v_sjo, v_user, 'INVOICE_HISTORY')).show_options->0->>'label' = 'All SJO invoice history', 'sjo: Show labels (history)';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_so.date_fields) e WHERE e->>'key' = 'invoice_date'), 'sjo: date fields';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_so.group_fields) e WHERE e->>'key' = 'country_id')
           AND EXISTS (SELECT 1 FROM jsonb_array_elements(v_so.group_fields) e WHERE e->>'key' = 'business_unit_id'), 'sjo: country / BU groupable';
        ASSERT EXISTS (SELECT 1 FROM jsonb_array_elements(v_so.summary_fields) e WHERE e->>'key' = 'amount'), 'sjo: amount can be summed';
        FOR v_rg IN SELECT e->>'key' AS k FROM jsonb_array_elements(v_so.group_fields) e LOOP
            PERFORM "LATAM_V2".usp_report_run(v_sjo, v_admin, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code'),
                'groupings', jsonb_build_array(jsonb_build_object('field', v_rg.k))), 1, 5);
        END LOOP;
        PERFORM "LATAM_V2".usp_report_run(v_sjo, v_admin, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code', 'urgent_invoice', 'invoice_id_formula'),
                'summaries', jsonb_build_object('urgent_invoice', jsonb_build_array('sum')), 'dateField', 'created_at', 'range', 'last-n-days', 'rangeN', 90), 1, 10);
        ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_sapp AND lower(name) = 'sjo invoice reports')
           AND EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_sapp AND lower(name) = 'sjo reports'), 'sjo: both folders';
        ASSERT (SELECT e.folder_id FROM "LATAM_V2".usp_report_entry_list(v_sjo, v_admin) e WHERE e.entry_key = 'REPORTS')
             = (SELECT f.id FROM "LATAM_V2".report_folders f WHERE f.application_id = v_sapp AND lower(f.name) = 'sjo invoice reports'), 'sjo: the entry lists the Salesforce folder';
        ASSERT EXISTS (SELECT 1 FROM "LATAM_V2".report_folder_shares s JOIN "LATAM_V2".report_folders f ON f.id = s.folder_id
                       WHERE f.application_id = v_sapp AND lower(f.name) = 'sjo invoice reports' AND s.subject_type = 'APP_USERS' AND s.access = 'VIEW'), 'sjo: folder viewable by all SJO users';
        -- H-PO-PD-007: the added SJO invoice columns and the N de OF formula
        ASSERT (SELECT count(*) FROM "LATAM_V2".usp_report_field_list(v_sjo, 'invoices') WHERE field_key IN
                ('record_type', 'po_number', 'of_number', 'of_number_text', 'cuit_due_date', 'bu_user_id', 'coding_user_id', 'of_approver_id', 'coding_completed',
                 'exception_comment', 'client_email', 'payment_term', 'po_completed', 'is_pending_exception', 'invoice_id_formula')) = 15, 'sjo: added columns in the catalog';
        PERFORM "LATAM_V2".usp_report_run(v_sjo, v_admin, 'INVOICES', jsonb_build_object('columns', jsonb_build_array('invoice_code', 'of_number_text', 'bu_user_id', 'po_completed'),
                'summaries', jsonb_build_object('po_completed', jsonb_build_array('sum'))), 1, 10);
    END;

    RAISE NOTICE 'test_report_options: all assertions passed';
END;
$$;

ROLLBACK;
