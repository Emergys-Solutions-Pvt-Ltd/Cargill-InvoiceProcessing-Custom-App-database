-- =====================================================================
-- "LATAM_V2".ufn_report_build - validates a report / view definition and builds its SQL parts (FROM, WHERE, SELECT,
-- ORDER BY, GROUP BY) over "LATAM_V2".vw_<bu>_invoice_summary v JOIN "LATAM_V2".<bu>_invoice i.
-- INVOICE_HISTORY raises CA400 "... not implemented yet": LATAM_V2 has no invoice audit log table.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_build(p_module_id uuid, p_user_id uuid, p_report_type text, p_definition jsonb, OUT from_sql text, OUT where_sql text, OUT select_sql text, OUT order_sql text, OUT group_expr text, OUT columns jsonb, OUT group_by jsonb)
 RETURNS record
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    v_type    text := upper(btrim(coalesce(p_report_type, '')));
    v_def     jsonb := coalesce(p_definition, '{}'::jsonb);
    v_schema  text;
    v_bu      text;
    v_found   boolean;
    v_fields  jsonb;
    v_cols    text[] := '{}';
    v_key     text;
    v_where   text[];
    v_order   text[] := '{}';
    v_show    text;
    v_filter  jsonb;
    v_field   jsonb;
    v_date    text;
    v_range   text;
    v_from    date;
    v_to      date;
    v_sort    text;
    v_dir     text;
    v_group   text;
    v_search  text;
    v_terms   text[];
BEGIN
    IF v_type NOT IN ('INVOICES', 'INVOICE_HISTORY') THEN
        RAISE EXCEPTION 'Report type must be INVOICES or INVOICE_HISTORY.' USING ERRCODE = 'CA400';
    END IF;
    SELECT true, "LATAM_V2".ufn_module_schema(a.app_code) INTO v_found, v_schema
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id AND a.is_active AND a.app_deleted_at IS NULL;
    IF v_found IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    v_bu := CASE v_schema WHEN 'gpp' THEN 'gp' ELSE v_schema END;
    -- LATAM_V2 has no invoice audit log table yet
    IF v_type = 'INVOICE_HISTORY' THEN
        RAISE EXCEPTION 'Invoice history reports are not implemented yet (the new database has no audit log table).' USING ERRCODE = 'CA400';
    END IF;
    SELECT jsonb_object_agg(c.field_key, jsonb_build_object('label', c.label, 'type', c.data_type, 'expr', c.expr))
    INTO v_fields
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, v_type) c;
    IF v_fields IS NULL THEN
        RAISE EXCEPTION 'This application has no invoices to report on.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def) <> 'object' THEN
        RAISE EXCEPTION 'The report definition must be an object.' USING ERRCODE = 'CA400';
    END IF;

    -- columns: 1-100 known fields, no duplicates
    IF jsonb_typeof(v_def->'columns') IS DISTINCT FROM 'array' OR jsonb_array_length(v_def->'columns') = 0 THEN
        RAISE EXCEPTION 'Choose at least one column.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_array_length(v_def->'columns') > 100 THEN
        RAISE EXCEPTION 'A report shows at most 100 columns.' USING ERRCODE = 'CA400';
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
        from_sql := format('FROM %1$I.%2$I v JOIN %1$I.%3$I i ON i."Id" = v.id', 'LATAM_V2', 'vw_' || v_bu || '_invoice_summary', v_bu || '_invoice');
        v_where := ARRAY[format('v.module_id = %L', p_module_id)];
    ELSE
        RAISE EXCEPTION 'Invoice history reports are not implemented yet.' USING ERRCODE = 'CA400';
    END IF;

    -- show: all | mine (assigned to the user; history: changed by the user)
    v_show := lower(coalesce(nullif(btrim(v_def->>'show'), ''), 'all'));
    IF v_show NOT IN ('all', 'mine') THEN
        RAISE EXCEPTION 'Show must be all or mine.' USING ERRCODE = 'CA400';
    END IF;
    IF v_show = 'mine' THEN
        v_where := v_where || CASE WHEN v_type = 'INVOICES' THEN format('v.assigned_user_id = %L', p_user_id)
                                   ELSE format('h.actor_user_id = %L', p_user_id) END;
    END IF;

    -- filters (all must match)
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
            v_where := v_where || "LATAM_V2".ufn_report_condition(v_field->>'expr', v_field->>'type', v_filter->>'operator',
                                                           v_filter->>'value', v_field->>'label');
        END LOOP;
    END IF;

    -- search (invoice list views): the invoice id or any shown text column contains the text
    IF length(coalesce(v_def->>'search', '')) > 200 THEN
        RAISE EXCEPTION 'Search text is limited to 200 characters.' USING ERRCODE = 'CA400';
    END IF;
    v_search := "LATAM_V2".ufn_like_contains(v_def->>'search');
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
        CASE v_range
            WHEN 'today'         THEN v_from := current_date; v_to := current_date;
            WHEN 'yesterday'     THEN v_from := current_date - 1; v_to := current_date - 1;
            WHEN 'this-week'     THEN v_from := date_trunc('week', current_date)::date; v_to := v_from + 6;
            WHEN 'last-week'     THEN v_from := date_trunc('week', current_date)::date - 7; v_to := v_from + 6;
            WHEN 'this-month'    THEN v_from := date_trunc('month', current_date)::date; v_to := (v_from + interval '1 month')::date - 1;
            WHEN 'last-month'    THEN v_from := (date_trunc('month', current_date) - interval '1 month')::date; v_to := date_trunc('month', current_date)::date - 1;
            WHEN 'this-quarter'  THEN v_from := date_trunc('quarter', current_date)::date; v_to := (v_from + interval '3 months')::date - 1;
            WHEN 'last-quarter'  THEN v_from := (date_trunc('quarter', current_date) - interval '3 months')::date; v_to := date_trunc('quarter', current_date)::date - 1;
            WHEN 'this-year'     THEN v_from := date_trunc('year', current_date)::date; v_to := (v_from + interval '1 year')::date - 1;
            WHEN 'last-year'     THEN v_from := (date_trunc('year', current_date) - interval '1 year')::date; v_to := date_trunc('year', current_date)::date - 1;
            WHEN 'last-7-days'   THEN v_from := current_date - 6; v_to := current_date;
            WHEN 'last-30-days'  THEN v_from := current_date - 29; v_to := current_date;
            WHEN 'last-60-days'  THEN v_from := current_date - 59; v_to := current_date;
            WHEN 'last-90-days'  THEN v_from := current_date - 89; v_to := current_date;
            WHEN 'last-120-days' THEN v_from := current_date - 119; v_to := current_date;
            WHEN 'custom' THEN
                BEGIN
                    v_from := nullif(btrim(v_def->>'from'), '')::date;
                    v_to := nullif(btrim(v_def->>'to'), '')::date;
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
                RAISE EXCEPTION 'Unknown time frame range ''%''.', v_range USING ERRCODE = 'CA400';
        END CASE;
        IF v_from IS NOT NULL THEN v_where := v_where || format('(%s)::date >= %L::date', v_fields->v_date->>'expr', v_from); END IF;
        IF v_to IS NOT NULL THEN v_where := v_where || format('(%s)::date <= %L::date', v_fields->v_date->>'expr', v_to); END IF;
    END IF;
    where_sql := array_to_string(v_where, ' AND ');

    -- grouping (one field) and sort
    v_group := nullif(btrim(v_def->>'groupBy'), '');
    IF v_group IS NOT NULL THEN
        IF NOT v_fields ? v_group THEN
            RAISE EXCEPTION 'Unknown group field ''%''.', v_group USING ERRCODE = 'CA400';
        END IF;
        group_expr := v_fields->v_group->>'expr';
        group_by := jsonb_build_object('key', v_group, 'label', v_fields->v_group->>'label', 'type', v_fields->v_group->>'type');
        v_order := v_order || format('(%s) ASC NULLS LAST', group_expr);
    END IF;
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
    v_order := v_order || CASE WHEN v_type = 'INVOICES' THEN 'v.id'::text ELSE 'h.event_seq DESC, c.chg->>''field'''::text END;
    order_sql := array_to_string(v_order, ', ');

    SELECT string_agg(format('%s AS %I', v_fields->k->>'expr', k), ', ' ORDER BY n)
    INTO select_sql
    FROM unnest(CASE WHEN v_group IS NULL OR v_group = ANY (v_cols) THEN v_cols ELSE v_cols || v_group END)
         WITH ORDINALITY AS t(k, n);
END;
$function$
;
