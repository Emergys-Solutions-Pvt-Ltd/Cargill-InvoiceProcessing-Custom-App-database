-- =====================================================================
-- latam_v3.ufn_report_build - checks a report definition and turns it into the parts of its query
-- Field expressions come from latam_v3.ufn_report_catalog and every user value enters only as a quoted literal,
-- so the parts are safe for EXECUTE in usp_report_run.
--
-- DEFINITION (jsonb; v1 definitions run unchanged, every v2 key is optional):
--   "columns":     ["invoice_code", "status", ...]            shown columns in order (1-100, catalog field keys)
--   "format":       "tabular" | "summary"                      (a grouping makes it summary; "matrix" is Round 2)
--   "filters":      [ { "id": "f1", "field": "status", "operator": "equals", "value": "A,B" | ["A","B"],
--                       "unlocked": true } ]                    value: one string (commas = any of) or a list; date fields also
--                                                              take relative values (LAST_N_DAYS:30, THIS_MONTH, TODAY ...);
--                                                              unlocked (default true) = changeable at run time; unlocked: true with no value =
--                                                              run-time placeholder (skipped until the run page / overrides give it a value)
--   "filterLogic":  "1 AND (2 OR 3)"                           default: all filters must match
--   "show":         "all" | "mine"
--   "dateField":    "<date / datetime field>" | null,  "range": see ufn_report_range ("all-time", "custom", "this-month",
--                   "last-n-days" ...),  "rangeN": n for the n-ranges,  "from" / "to": "YYYY-MM-DD" for "custom"
--   "groupings":    [ { "field": "status", "granularity": "day|week|month|calendar-month|quarter|calendar-quarter|year|fiscal-quarter|fiscal-year|day-of-week|day-of-month" (date fields, default day),
--                       "sort": "asc|desc" } ]                 1-2 levels ("groupBy": "<field>" = one level, still accepted)
--   "summaries":    { "amount": ["sum","avg","min","max","count"] }   shown columns only; sum / avg need a number field
--   "showDetails":  true | false (hide the rows, keep group headers and totals),  "subtotals": true,  "grandTotal": true
--   "sortBy" / "sortDir": "<field>" / "asc|desc",  "search": free text (invoice list views)
--   Round 2, refused for now (CA400): matrix, buckets, formulas, crossFilters, chart, rowLimit, highlights
--
-- Request:  p_module_id, p_user_id (for show = mine), p_report_type INVOICES | INVOICE_HISTORY | GP_PO_LINES | GP_PO_IMPUTATION,
--           p_definition
-- Response: from_sql ("FROM ..."), where_sql, select_sql (columns + group fields aliased by field key, + __g1 / __g2 =
--           group values), order_sql, group_expr (first grouping expression, NULL = none),
--           columns [{ key, label, type }], group_by (first grouping { key, label, type } or NULL),
--           groupings [{ key, label, type, granularity, sort }], group_exprs / group_fmts / group_dirs (SQL per level:
--           typed value, json value template with {v}, ASC | DESC), summaries [{ key, label, fn }], summary_sql (an aggregate
--           expression giving { "<key>": { "<fn>": value } }, NULL = none), options { format, showDetails, subtotals, grandTotal }
-- Errors:   CA400 invalid type / definition, CA404 unknown module
-- Used by: usp_report_run, usp_report_create, usp_report_update, usp_invoice_view_create / _update / _run
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_build(
    p_module_id    uuid,
    p_user_id      uuid,
    p_report_type  text,
    p_definition   jsonb,
    OUT from_sql   text,
    OUT where_sql  text,
    OUT select_sql text,
    OUT order_sql  text,
    OUT group_expr text,
    OUT columns    jsonb,
    OUT group_by   jsonb,
    OUT groupings  jsonb,
    OUT group_exprs text[],
    OUT group_fmts  text[],
    OUT group_dirs  text[],
    OUT summaries  jsonb,
    OUT summary_sql text,
    OUT options    jsonb
)
LANGUAGE plpgsql
STABLE
SET datestyle = 'ISO, YMD'
AS $$
DECLARE
    v_type    text := upper(btrim(coalesce(p_report_type, '')));
    v_def     jsonb := coalesce(p_definition, '{}'::jsonb);
    v_schema  text;
    v_found   boolean;
    v_fields  jsonb;
    v_cols    text[] := '{}';
    v_key     text;
    v_where   text[];
    v_conds   text[] := '{}';
    v_order   text[] := '{}';
    v_show    text;
    v_ws      integer;
    v_fy      integer;
    v_filter  jsonb;
    v_field   jsonb;
    v_vals    text[];
    v_date    text;
    v_range   text;
    v_n       integer;
    v_from    date;
    v_to      date;
    v_sort    text;
    v_dir     text;
    v_group   jsonb;
    v_gkeys   text[] := '{}';
    v_gkey    text;
    v_gtype   text;
    v_gran    text;
    v_gsort   text;
    v_gexpr   text;
    v_gfmt    text;
    v_search  text;
    v_terms   text[];
    v_format  text;
    v_sum     text;
    v_fn      text;
    v_ftype   text;
    v_sums    jsonb := '[]'::jsonb;
    v_sumsql  text[] := '{}';
    v_fnsql   text[];
    v_item    jsonb;
    v_extra   text[];
    v_alias   text;
    v_bool    boolean;
BEGIN
    IF v_type NOT IN ('INVOICES', 'INVOICE_HISTORY', 'GP_PO_LINES', 'GP_PO_IMPUTATION') THEN
        RAISE EXCEPTION 'Report type must be INVOICES, INVOICE_HISTORY, GP_PO_LINES or GP_PO_IMPUTATION.' USING ERRCODE = 'CA400';
    END IF;
    SELECT true, a.db_schema INTO v_found, v_schema
    FROM latam_v3.app_modules m JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE m.id = p_module_id;
    IF v_found IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF v_type IN ('GP_PO_LINES', 'GP_PO_IMPUTATION') AND v_schema <> 'gpp' THEN
        RAISE EXCEPTION 'The report type % is only available for the GP application.', v_type USING ERRCODE = 'CA400';
    END IF;
    SELECT jsonb_object_agg(c.field_key, jsonb_build_object('label', c.label, 'type', c.data_type, 'expr', c.expr))
    INTO v_fields
    FROM latam_v3.ufn_report_catalog(p_module_id, v_type) c;
    IF v_fields IS NULL THEN
        RAISE EXCEPTION 'This application has no invoices to report on.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def) <> 'object' THEN
        RAISE EXCEPTION 'The report definition must be an object.' USING ERRCODE = 'CA400';
    END IF;
    FOREACH v_key IN ARRAY ARRAY['matrix', 'buckets', 'formulas', 'crossFilters', 'chart', 'rowLimit', 'highlights'] LOOP
        IF v_def ? v_key AND jsonb_typeof(v_def->v_key) NOT IN ('null') AND v_def->v_key NOT IN ('[]'::jsonb, '{}'::jsonb, 'false'::jsonb) THEN
            RAISE EXCEPTION '''%'' is not supported yet.', v_key USING ERRCODE = 'CA400';
        END IF;
    END LOOP;

    -- columns: 1-200 known fields, no duplicates
    IF jsonb_typeof(v_def->'columns') IS DISTINCT FROM 'array' OR jsonb_array_length(v_def->'columns') = 0 THEN
        RAISE EXCEPTION 'Choose at least one column.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_array_length(v_def->'columns') > 200 THEN
        RAISE EXCEPTION 'A report shows at most 200 columns.' USING ERRCODE = 'CA400';
    END IF;
    FOR v_key IN SELECT jsonb_array_elements_text(v_def->'columns') LOOP
        IF NOT v_fields ? v_key THEN
            RAISE EXCEPTION 'Unknown column ''%''.', v_key USING ERRCODE = 'CA400';
        END IF;
        IF v_key = ANY (v_cols) THEN
            RAISE EXCEPTION 'Column ''%'' is chosen twice.', v_fields->v_key->>'label' USING ERRCODE = 'CA400';
        END IF;
        v_cols := v_cols || v_key;
    END LOOP;
    SELECT jsonb_agg(jsonb_build_object('key', k, 'label', v_fields->k->>'label', 'type', v_fields->k->>'type') ORDER BY n)
    INTO columns
    FROM unnest(v_cols) WITH ORDINALITY AS t(k, n);

    -- source rows of the module
    IF v_type = 'INVOICES' THEN
        from_sql := format('FROM latam_v3.%1$I v JOIN latam_v3.%2$I i ON i.id = v.id', 'vw_' || v_schema || '_invoice_summary', v_schema || '_invoices');
        v_where := ARRAY[format('v.module_id = %L', p_module_id)];
    ELSIF v_type = 'INVOICE_HISTORY' THEN
        from_sql := format('FROM latam_v3.app_invoice_audit_log h'
            ' JOIN latam_v3.%1$I v ON v.id = h.invoice_id'
            ' JOIN latam_v3.%2$I i ON i.id = h.invoice_id'
            ' LEFT JOIN latam_v3.app_auth_users hu ON hu.id = h.actor_user_id'
            ' LEFT JOIN LATERAL jsonb_array_elements(CASE WHEN jsonb_typeof(h.changes) = ''array'' THEN h.changes END) c(chg) ON true',
            'vw_' || v_schema || '_invoice_summary', v_schema || '_invoices');
        v_where := ARRAY[format('h.app_schema = %L', v_schema), format('v.module_id = %L', p_module_id)];
    ELSIF v_type = 'GP_PO_LINES' THEN
        from_sql := 'FROM latam_v3.gpp_po_numbers p'
            ' LEFT JOIN latam_v3.vw_gpp_invoice_summary v ON v.id = p.invoice_id'
            ' LEFT JOIN latam_v3.gpp_invoices i ON i.id = p.invoice_id'
            ' LEFT JOIN latam_v3.app_auth_users pcu ON pcu.id = p.created_by'
            ' LEFT JOIN latam_v3.app_auth_users puu ON puu.id = p.updated_by';
        v_where := ARRAY[format('(v.module_id = %L OR p.invoice_id IS NULL)', p_module_id)];
    ELSE
        from_sql := 'FROM latam_v3.gpp_po_imputations m'
            ' LEFT JOIN latam_v3.vw_gpp_invoice_summary v ON v.id = m.invoice_id'
            ' LEFT JOIN latam_v3.gpp_invoices i ON i.id = m.invoice_id'
            ' LEFT JOIN latam_v3.app_auth_users mcu ON mcu.id = m.created_by'
            ' LEFT JOIN latam_v3.app_auth_users muu ON muu.id = m.updated_by';
        v_where := ARRAY[format('(v.module_id = %L OR m.invoice_id IS NULL)', p_module_id)];
    END IF;

    v_ws := latam_v3.ufn_report_user_week_start(p_user_id);
    v_fy := latam_v3.ufn_report_setting('fiscal_year_start_month', '1')::integer;

    -- show: all | mine (invoices: assigned to the user; history / PO kinds: changed / created by the user)
    v_show := lower(coalesce(nullif(btrim(v_def->>'show'), ''), 'all'));
    IF v_show NOT IN ('all', 'mine') THEN
        RAISE EXCEPTION 'Show must be all or mine.' USING ERRCODE = 'CA400';
    END IF;
    IF v_show = 'mine' THEN
        v_where := v_where || CASE v_type
            WHEN 'INVOICES'        THEN format('i.assigned_user_id = %L', p_user_id)
            WHEN 'INVOICE_HISTORY' THEN format('h.actor_user_id = %L', p_user_id)
            WHEN 'GP_PO_LINES'     THEN format('p.created_by = %L', p_user_id)
            ELSE                        format('m.created_by = %L', p_user_id) END;
    END IF;

    -- filters (all must match, or the filter logic)
    IF v_def ? 'filters' AND jsonb_typeof(v_def->'filters') NOT IN ('array', 'null') THEN
        RAISE EXCEPTION 'Filters must be a list.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def->'filters') = 'array' THEN
        IF jsonb_array_length(v_def->'filters') > 30 THEN
            RAISE EXCEPTION 'A report has at most 30 filters.' USING ERRCODE = 'CA400';
        END IF;
        FOR v_filter IN SELECT jsonb_array_elements(v_def->'filters') LOOP
            v_field := v_fields->(v_filter->>'field');
            IF v_field IS NULL THEN
                RAISE EXCEPTION 'Unknown filter field ''%''.', coalesce(v_filter->>'field', '') USING ERRCODE = 'CA400';
            END IF;
            IF jsonb_typeof(v_filter->'value') = 'array' THEN
                SELECT coalesce(array_agg(x), '{}') INTO v_vals FROM jsonb_array_elements_text(v_filter->'value') x;
            ELSE
                v_vals := ARRAY(SELECT btrim(x) FROM unnest(string_to_array(coalesce(v_filter->>'value', ''), ',')) x);
            END IF;
            -- run-time placeholder: an unlocked filter without a value is skipped until the run page / overrides give it one
            IF cardinality(ARRAY(SELECT x FROM unnest(v_vals) x WHERE btrim(coalesce(x, '')) <> '')) = 0
               AND lower(coalesce(v_filter->>'operator', '')) NOT IN ('is-empty', 'is-not-empty')
               AND coalesce((v_filter->>'unlocked')::boolean, false) THEN
                v_conds := v_conds || 'true'::text;
                CONTINUE;
            END IF;
            v_conds := v_conds || latam_v3.ufn_report_condition(v_field->>'expr', v_field->>'type', v_filter->>'operator',
                                                                  v_vals, v_field->>'label', v_ws);
        END LOOP;
        IF cardinality(v_conds) > 0 THEN
            v_where := v_where || latam_v3.ufn_report_logic(v_def->>'filterLogic', v_conds);
        ELSIF nullif(btrim(v_def->>'filterLogic'), '') IS NOT NULL THEN
            RAISE EXCEPTION 'Filter logic needs filters.' USING ERRCODE = 'CA400';
        END IF;
    ELSIF nullif(btrim(v_def->>'filterLogic'), '') IS NOT NULL THEN
        RAISE EXCEPTION 'Filter logic needs filters.' USING ERRCODE = 'CA400';
    END IF;

    -- search (invoice list views): the invoice id or any shown text column contains the text
    IF length(coalesce(v_def->>'search', '')) > 200 THEN
        RAISE EXCEPTION 'Search text is limited to 200 characters.' USING ERRCODE = 'CA400';
    END IF;
    v_search := latam_v3.ufn_like_contains(v_def->>'search');
    IF v_search IS NOT NULL THEN
        SELECT array_agg(format('(%s)::text ILIKE %L', v_fields->k->>'expr', v_search) ORDER BY n)
        INTO v_terms
        FROM (SELECT DISTINCT ON (k) k, n FROM unnest(array_prepend('invoice_code', v_cols)) WITH ORDINALITY AS t(k, n) ORDER BY k, n) u
        WHERE v_fields->k->>'type' = 'text';
        v_where := v_where || ('(' || coalesce(array_to_string(v_terms, ' OR '), 'false') || ')');
    END IF;

    -- time frame: a date field and a range (relative ranges use the database's current date)
    v_date := nullif(btrim(v_def->>'dateField'), '');
    v_range := lower(coalesce(nullif(btrim(v_def->>'range'), ''), 'all-time'));
    IF v_date IS NOT NULL AND (NOT v_fields ? v_date OR v_fields->v_date->>'type' NOT IN ('date', 'datetime')) THEN
        RAISE EXCEPTION 'The time frame needs a date field.' USING ERRCODE = 'CA400';
    END IF;
    IF v_range <> 'all-time' THEN
        IF v_date IS NULL THEN
            RAISE EXCEPTION 'Choose the date field of the time frame.' USING ERRCODE = 'CA400';
        END IF;
        IF v_range = 'custom' THEN
            BEGIN
                IF coalesce(btrim(v_def->>'from'), '') !~ '^([0-9]{4}-[0-9]{2}-[0-9]{2})?$'
                   OR coalesce(btrim(v_def->>'to'), '') !~ '^([0-9]{4}-[0-9]{2}-[0-9]{2})?$' THEN
                    RAISE EXCEPTION 'bad';
                END IF;
                v_from := to_date(nullif(btrim(v_def->>'from'), ''), 'YYYY-MM-DD');
                v_to := to_date(nullif(btrim(v_def->>'to'), ''), 'YYYY-MM-DD');
            EXCEPTION WHEN others THEN
                RAISE EXCEPTION 'From and To must be dates (YYYY-MM-DD).' USING ERRCODE = 'CA400';
            END;
            IF v_from IS NULL AND v_to IS NULL THEN
                RAISE EXCEPTION 'A custom time frame needs From or To.' USING ERRCODE = 'CA400';
            END IF;
            IF v_from > v_to THEN
                RAISE EXCEPTION 'From must not be after To.' USING ERRCODE = 'CA400';
            END IF;
        ELSE
            BEGIN
                v_n := nullif(btrim(coalesce(v_def->>'rangeN', '')), '')::integer;
            EXCEPTION WHEN others THEN
                RAISE EXCEPTION 'RangeN must be a whole number.' USING ERRCODE = 'CA400';
            END;
            SELECT r.d_from, r.d_to INTO v_from, v_to FROM latam_v3.ufn_report_range(v_range, v_n, current_date, v_ws, v_fy) r;
        END IF;
        IF v_from IS NOT NULL THEN v_where := v_where || format('(%s)::date >= %L::date', v_fields->v_date->>'expr', v_from); END IF;
        IF v_to IS NOT NULL THEN v_where := v_where || format('(%s)::date <= %L::date', v_fields->v_date->>'expr', v_to); END IF;
    END IF;
    where_sql := array_to_string(v_where, ' AND ');

    -- groupings (1-2 levels; the v1 key groupBy = one level)
    IF v_def ? 'groupings' AND jsonb_typeof(v_def->'groupings') NOT IN ('array', 'null') THEN
        RAISE EXCEPTION 'Groupings must be a list.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def->'groupings') = 'array' AND jsonb_array_length(v_def->'groupings') > 0 THEN
        IF jsonb_array_length(v_def->'groupings') > 2 THEN
            RAISE EXCEPTION 'A report has at most 2 grouping levels.' USING ERRCODE = 'CA400';
        END IF;
        v_extra := ARRAY(SELECT jsonb_array_elements(v_def->'groupings')::text);   -- kept in order
    ELSIF nullif(btrim(v_def->>'groupBy'), '') IS NOT NULL THEN
        v_extra := ARRAY[jsonb_build_object('field', btrim(v_def->>'groupBy'))::text];
    ELSE
        v_extra := '{}';
    END IF;
    groupings := '[]'::jsonb;
    group_exprs := '{}'; group_fmts := '{}'; group_dirs := '{}';
    FOREACH v_sum IN ARRAY v_extra LOOP
        v_group := v_sum::jsonb;
        v_gkey := CASE WHEN jsonb_typeof(v_group) = 'object' THEN nullif(btrim(v_group->>'field'), '') ELSE NULL END;
        IF v_gkey IS NULL OR NOT v_fields ? v_gkey THEN
            RAISE EXCEPTION 'Unknown group field ''%''.', coalesce(v_gkey, '') USING ERRCODE = 'CA400';
        END IF;
        IF v_gkey = ANY (v_gkeys) THEN
            RAISE EXCEPTION 'Group field ''%'' is used twice.', v_fields->v_gkey->>'label' USING ERRCODE = 'CA400';
        END IF;
        v_gtype := v_fields->v_gkey->>'type';
        v_gsort := lower(coalesce(nullif(btrim(v_group->>'sort'), ''), 'asc'));
        IF v_gsort NOT IN ('asc', 'desc') THEN
            RAISE EXCEPTION 'Group sort must be asc or desc.' USING ERRCODE = 'CA400';
        END IF;
        v_gran := NULL;
        IF v_gtype IN ('date', 'datetime') THEN
            v_gran := lower(coalesce(nullif(btrim(v_group->>'granularity'), ''), 'day'));
            IF v_gran NOT IN ('day', 'week', 'month', 'calendar-month', 'quarter', 'calendar-quarter', 'year',
                              'fiscal-quarter', 'fiscal-year', 'day-of-week', 'day-of-month') THEN
                RAISE EXCEPTION 'Group granularity must be day, week, month, calendar-month, quarter, calendar-quarter, year, fiscal-quarter, fiscal-year, day-of-week or day-of-month.' USING ERRCODE = 'CA400';
            END IF;
            v_gexpr := CASE v_gran
                WHEN 'day'              THEN format('((%s)::date)', v_fields->v_gkey->>'expr')
                WHEN 'week'             THEN format('latam_v3.ufn_report_period_start(''week'', (%s)::date, %s, %s)', v_fields->v_gkey->>'expr', v_ws, v_fy)
                WHEN 'fiscal-quarter'   THEN format('latam_v3.ufn_report_period_start(''fiscal-quarter'', (%s)::date, %s, %s)', v_fields->v_gkey->>'expr', v_ws, v_fy)
                WHEN 'fiscal-year'      THEN format('latam_v3.ufn_report_period_start(''fiscal-year'', (%s)::date, %s, %s)', v_fields->v_gkey->>'expr', v_ws, v_fy)
                WHEN 'calendar-month'   THEN format('extract(month FROM (%s)::date)::integer', v_fields->v_gkey->>'expr')
                WHEN 'calendar-quarter' THEN format('extract(quarter FROM (%s)::date)::integer', v_fields->v_gkey->>'expr')
                WHEN 'day-of-week'      THEN format('extract(dow FROM (%s)::date)::integer', v_fields->v_gkey->>'expr')
                WHEN 'day-of-month'     THEN format('extract(day FROM (%s)::date)::integer', v_fields->v_gkey->>'expr')
                ELSE format('date_trunc(%L, (%s)::date)::date', v_gran, v_fields->v_gkey->>'expr') END;
            v_gfmt := CASE
                WHEN v_gran IN ('calendar-month', 'calendar-quarter', 'day-of-week', 'day-of-month') THEN 'to_jsonb({v})'
                WHEN v_gran IN ('fiscal-quarter', 'fiscal-year') THEN format('to_jsonb(latam_v3.ufn_report_fiscal_label(%L, {v}, %s))', v_gran, v_fy)
                ELSE format('to_jsonb(to_char({v}, %L))',
                            CASE v_gran WHEN 'month' THEN 'YYYY-MM' WHEN 'quarter' THEN 'YYYY-"Q"Q' WHEN 'year' THEN 'YYYY' ELSE 'YYYY-MM-DD' END) END;
        ELSE
            v_gexpr := format('(%s)', v_fields->v_gkey->>'expr');
            v_gfmt := 'to_jsonb({v})';
        END IF;
        v_gkeys := v_gkeys || v_gkey;
        group_exprs := group_exprs || v_gexpr;
        group_fmts := group_fmts || v_gfmt;
        group_dirs := group_dirs || upper(v_gsort);
        groupings := groupings || jsonb_build_array(jsonb_strip_nulls(jsonb_build_object(
            'key', v_gkey, 'label', v_fields->v_gkey->>'label', 'type', v_gtype, 'granularity', v_gran, 'sort', v_gsort)));
        v_order := v_order || format('%s %s NULLS LAST', v_gexpr, upper(v_gsort));
    END LOOP;
    IF cardinality(v_gkeys) > 0 THEN
        group_expr := group_exprs[1];
        group_by := jsonb_build_object('key', v_gkeys[1], 'label', v_fields->v_gkeys[1]->>'label', 'type', v_fields->v_gkeys[1]->>'type');
    END IF;

    -- format
    v_format := lower(coalesce(nullif(btrim(v_def->>'format'), ''), CASE WHEN cardinality(v_gkeys) > 0 THEN 'summary' ELSE 'tabular' END));
    IF v_format = 'matrix' THEN
        RAISE EXCEPTION '''matrix'' is not supported yet.' USING ERRCODE = 'CA400';
    ELSIF v_format NOT IN ('tabular', 'summary') THEN
        RAISE EXCEPTION 'Format must be tabular or summary.' USING ERRCODE = 'CA400';
    END IF;
    IF cardinality(v_gkeys) > 0 THEN v_format := 'summary'; END IF;

    -- column summaries
    IF v_def ? 'summaries' AND jsonb_typeof(v_def->'summaries') NOT IN ('object', 'null') THEN
        RAISE EXCEPTION 'Summaries must be an object { "<column>": ["sum", ...] }.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def->'summaries') = 'object' THEN
        FOR v_key IN SELECT jsonb_object_keys(v_def->'summaries') LOOP
            IF NOT v_key = ANY (v_cols) THEN
                RAISE EXCEPTION 'The summary column ''%'' is not one of the report''s columns.', v_key USING ERRCODE = 'CA400';
            END IF;
            IF jsonb_typeof(v_def->'summaries'->v_key) <> 'array' THEN
                RAISE EXCEPTION 'The summaries of ''%'' must be a list.', v_key USING ERRCODE = 'CA400';
            END IF;
            v_ftype := v_fields->v_key->>'type';
            v_fnsql := '{}';
            FOR v_fn IN SELECT DISTINCT lower(x) FROM jsonb_array_elements_text(v_def->'summaries'->v_key) x LOOP
                IF v_fn NOT IN ('sum', 'avg', 'min', 'max', 'count') THEN
                    RAISE EXCEPTION 'Summary ''%'' is not available (sum, avg, min, max, count).', v_fn USING ERRCODE = 'CA400';
                END IF;
                IF v_fn IN ('sum', 'avg') AND v_ftype <> 'number' AND NOT (v_fn = 'sum' AND v_ftype = 'boolean') THEN
                    RAISE EXCEPTION 'Summary ''%'' needs a number column, not %.', v_fn, v_fields->v_key->>'label' USING ERRCODE = 'CA400';
                END IF;
                IF v_fn IN ('min', 'max') AND v_ftype IN ('boolean') THEN
                    RAISE EXCEPTION 'Summary ''%'' is not available for the yes / no column %.', v_fn, v_fields->v_key->>'label' USING ERRCODE = 'CA400';
                END IF;
                v_fnsql := v_fnsql || format('%L, %s', v_fn, CASE v_fn
                    WHEN 'count' THEN format('count(%s)', v_fields->v_key->>'expr')
                    WHEN 'sum'   THEN CASE WHEN v_ftype = 'boolean' THEN format('sum((%s)::int)', v_fields->v_key->>'expr')   -- number of checked rows
                                     ELSE format('sum((%s)::numeric)', v_fields->v_key->>'expr') END
                    WHEN 'avg'   THEN format('avg((%s)::numeric)', v_fields->v_key->>'expr')
                    ELSE format('%s(%s)', v_fn, v_fields->v_key->>'expr') END);
                v_sums := v_sums || jsonb_build_array(jsonb_build_object('key', v_key, 'label', v_fields->v_key->>'label', 'fn', v_fn));
            END LOOP;
            IF cardinality(v_fnsql) > 0 THEN
                v_sumsql := v_sumsql || format('%L, jsonb_build_object(%s)', v_key, array_to_string(v_fnsql, ', '));
            END IF;
        END LOOP;
    END IF;
    summaries := v_sums;
    IF cardinality(v_sumsql) > 0 THEN
        IF cardinality(v_sumsql) > 100 THEN
            RAISE EXCEPTION 'Too many summaries.' USING ERRCODE = 'CA400';
        END IF;
        summary_sql := format('jsonb_build_object(%s)', array_to_string(v_sumsql, ', '));
    END IF;

    -- display flags
    FOREACH v_key IN ARRAY ARRAY['showDetails', 'subtotals', 'grandTotal'] LOOP
        IF v_def ? v_key AND jsonb_typeof(v_def->v_key) NOT IN ('boolean', 'null') THEN
            RAISE EXCEPTION '% must be true or false.', v_key USING ERRCODE = 'CA400';
        END IF;
    END LOOP;
    options := jsonb_build_object(
        'format', v_format,
        'showDetails', coalesce((v_def->>'showDetails')::boolean, true),
        'subtotals', coalesce((v_def->>'subtotals')::boolean, true),
        'grandTotal', coalesce((v_def->>'grandTotal')::boolean, true));

    -- sort
    v_sort := nullif(btrim(v_def->>'sortBy'), '');
    v_dir := upper(coalesce(nullif(btrim(v_def->>'sortDir'), ''), 'asc'));
    IF v_dir NOT IN ('ASC', 'DESC') THEN
        RAISE EXCEPTION 'Sort direction must be asc or desc.' USING ERRCODE = 'CA400';
    END IF;
    IF v_sort IS NOT NULL AND NOT v_fields ? v_sort THEN
        RAISE EXCEPTION 'Unknown sort field ''%''.', v_sort USING ERRCODE = 'CA400';
    END IF;
    IF v_sort IS NOT NULL THEN
        v_order := v_order || format('(%s) %s NULLS LAST', v_fields->v_sort->>'expr', v_dir);
    ELSIF v_date IS NOT NULL THEN
        v_order := v_order || format('(%s) DESC NULLS LAST', v_fields->v_date->>'expr');
    ELSE
        v_order := v_order || format('(%s) ASC NULLS LAST', v_fields->v_cols[1]->>'expr');
    END IF;
    v_order := v_order || CASE v_type
        WHEN 'INVOICES' THEN 'v.id'::text
        WHEN 'INVOICE_HISTORY' THEN 'h.event_seq DESC, c.chg->>''field'''::text
        WHEN 'GP_PO_LINES' THEN 'p.id'::text
        ELSE 'm.id'::text END;
    order_sql := array_to_string(v_order, ', ');

    -- select list: the columns, the group fields not shown, and the group values (__g1, __g2)
    SELECT string_agg(format('%s AS %I', v_fields->k->>'expr', k), ', ' ORDER BY n)
    INTO select_sql
    FROM unnest(v_cols || ARRAY(SELECT g FROM unnest(v_gkeys) g WHERE NOT g = ANY (v_cols))) WITH ORDINALITY AS t(k, n);
    FOR v_n IN 1 .. cardinality(v_gkeys) LOOP
        select_sql := select_sql || format(', %s AS %I', replace(group_fmts[v_n], '{v}', group_exprs[v_n]), '__g' || v_n);
    END LOOP;
END;
$$;
