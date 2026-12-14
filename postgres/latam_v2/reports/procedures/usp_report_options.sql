-- =====================================================================
-- "LATAM_V2".usp_report_options - the run-page options of a report kind, as Salesforce offers them: the Time Frame Date Field and
-- Range lists, "Show" (All / My ...) and "Summarize information by". One row; the UI does not guess any list.
-- Request:  p_module_id, p_user_id (week start by the user's language preference), p_report_type (the 4 kinds, case-insensitive)
-- Response: "LATAM_V2".udt_report_options_result
--   date_fields    every date / datetime field of the kind (the catalog fields of type date / datetime)
--   ranges         usp_report_range_list for the user (key, label, needsN, fixedN, needsDates, group, from, to)
--   show_options   all / mine, labelled "All GP invoice" / "My GP invoice" (history: "... invoice history", PO kind: "... PO",
--                  imputation kind: "... PO imputation"). "mine" = invoices assigned to the user; history rows changed by the
--                  user; PO / imputation rows created by the user (see ufn_report_build).
--   group_fields   Salesforce rule: text (not long text), picklist, date / datetime, lookup, checkbox; not number / currency.
--                  Date fields list their granularities. Long text fields (observations, comments ...) are the ones named in v_long below.
--   summary_fields number fields (a column summary can be sum / avg / min / max / count)
-- Errors:   CA400 invalid type, CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_options(p_module_id uuid, p_user_id uuid, p_report_type text)
RETURNS "LATAM_V2".udt_report_options_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_type  text := upper(btrim(coalesce(p_report_type, '')));
    v_code  text;
    v_noun  text;
    v_ws    integer := "LATAM_V2".ufn_report_user_week_start(p_user_id);
    -- long text areas of the invoice tables: not groupable (Salesforce)
    v_long  text[] := ARRAY['observation', 'reject_observation', 'admin_observation', 'approval_observation', 'cbs_observation',
                            'credit_note_comments', 'notes', 'description', 'additional_info', 'attachment_name_before_change',
                            'computation_formula', 'old_value', 'new_value', 'imp_observations', 'imp_description', 'general_comment', 'np'];
    v_grans jsonb := '["day","week","month","calendar-month","quarter","calendar-quarter","year","fiscal-quarter","fiscal-year","day-of-week","day-of-month"]';
    v_res   "LATAM_V2".udt_report_options_result;
BEGIN
    IF v_type NOT IN ('INVOICES', 'INVOICE_HISTORY', 'GP_PO_LINES', 'GP_PO_IMPUTATION') THEN
        RAISE EXCEPTION 'Report type must be INVOICES, INVOICE_HISTORY, GP_PO_LINES or GP_PO_IMPUTATION.' USING ERRCODE = 'CA400';
    END IF;
    SELECT upper(a.code) INTO v_code FROM app.app_modules m JOIN app.applications a ON a.id = m.application_id WHERE m.id = p_module_id;
    IF v_code IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    v_noun := CASE v_type WHEN 'INVOICES' THEN 'invoice' WHEN 'INVOICE_HISTORY' THEN 'invoice history'
                          WHEN 'GP_PO_LINES' THEN 'PO' ELSE 'PO imputation' END;

    v_res.report_type := v_type;
    SELECT coalesce(jsonb_agg(jsonb_build_object('key', c.field_key, 'label', c.label, 'type', c.data_type) ORDER BY c.sort_order), '[]')
    INTO v_res.date_fields
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, v_type) c WHERE c.data_type IN ('date', 'datetime');
    SELECT coalesce(jsonb_agg(jsonb_strip_nulls(jsonb_build_object('key', c.field_key, 'label', c.label, 'type', c.data_type,
               'granularities', CASE WHEN c.data_type IN ('date', 'datetime') THEN v_grans END)) ORDER BY c.sort_order), '[]')
    INTO v_res.group_fields
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, v_type) c
    WHERE c.data_type IN ('text', 'boolean', 'date', 'datetime') AND NOT (c.field_key = ANY (v_long)) AND c.field_key NOT LIKE '%record\_id';
    SELECT coalesce(jsonb_agg(jsonb_build_object('key', c.field_key, 'label', c.label,
               'aggregates', '["sum","avg","min","max","count"]'::jsonb) ORDER BY c.sort_order), '[]')
    INTO v_res.summary_fields
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, v_type) c WHERE c.data_type = 'number';
    SELECT coalesce(jsonb_agg(jsonb_build_object('key', r.range_key, 'label', r.label, 'needsN', r.needs_n, 'fixedN', r.fixed_n,
               'needsDates', r.needs_dates, 'group', r.group_name, 'from', r.d_from, 'to', r.d_to) ORDER BY r.sort_order), '[]')
    INTO v_res.ranges
    FROM "LATAM_V2".usp_report_range_list(p_user_id) r;
    v_res.show_options := jsonb_build_array(jsonb_build_object('key', 'all', 'label', 'All ' || v_code || ' ' || v_noun),
                                            jsonb_build_object('key', 'mine', 'label', 'My ' || v_code || ' ' || v_noun));
    v_res.week_start := v_ws;
    v_res.fiscal_year_start_month := "LATAM_V2".ufn_report_setting('fiscal_year_start_month', '1')::integer;
    RETURN v_res;
END;
$$;
