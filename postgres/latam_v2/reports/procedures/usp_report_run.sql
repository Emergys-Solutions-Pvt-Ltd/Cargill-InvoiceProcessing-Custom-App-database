-- =====================================================================
-- "LATAM_V2".usp_report_run - one page (or all rows) of a report's results: run page, builder Preview, Export, Printable view
-- Runs a definition (saved, or changed on the page / in the builder and not saved). The caller checks that the
-- user may see a saved report (usp_report_get); any user of the module may run a definition.
-- Request:  p_module_id, p_user_id (show = mine), p_report_type INVOICES | INVOICE_HISTORY | GP_PO_LINES | GP_PO_IMPUTATION,
--           p_definition (see "LATAM_V2".ufn_report_build),
--           p_page (1-based, clamped), p_page_size (1-5000; 0 = ALL rows, for Export; at most 1,000,000),
--           p_overrides: run-time changes that are not saved (see "LATAM_V2".ufn_report_apply_overrides): unlocked filter values,
--           extra filters, show, time frame, groupings, sort, showDetails ... NULL = none
-- Response: "LATAM_V2".udt_report_run_result (one row): columns, rows (this page), group headers with counts and
--           column summaries per group (whole result, up to 5,000 per level), grand total, options
-- Errors:   CA400 invalid page size / type / definition / overrides, CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_run(
    p_module_id    uuid,
    p_user_id      uuid,
    p_report_type  text,
    p_definition   jsonb,
    p_page         integer DEFAULT 1,
    p_page_size    integer DEFAULT 50,
    p_overrides    jsonb   DEFAULT NULL
)
RETURNS "LATAM_V2".udt_report_run_result
LANGUAGE plpgsql
STABLE
SET datestyle = 'ISO, YMD'
AS $$
DECLARE
    q         record;
    v_def     jsonb;
    v_total   integer;
    v_pages   integer;
    v_page    integer;
    v_rows    jsonb;
    v_groups  jsonb;
    v_headers jsonb := '[]'::jsonb;
    v_level   jsonb;
    v_grand   jsonb;
    v_lvl     integer;
    v_n       integer := 0;
    v_show    boolean;
    v_limit   text;
    v_sum     text;
    v_paths   text;
    v_inner   text;
    v_ord     text;
    i         integer;
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 0 AND 5000 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 5000 (0 = all rows).' USING ERRCODE = 'CA400';
    END IF;
    v_def := "LATAM_V2".ufn_report_apply_overrides(p_definition, p_overrides);
    SELECT * INTO q FROM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, p_report_type, v_def);
    v_show := coalesce((q.options->>'showDetails')::boolean, true);
    v_sum := coalesce(q.summary_sql, '''{}''::jsonb');
    v_n := coalesce(cardinality(q.group_exprs), 0);

    EXECUTE format('SELECT count(*)::integer %s WHERE %s', q.from_sql, q.where_sql) INTO v_total;
    IF p_page_size = 0 THEN
        IF v_total > 1000000 THEN
            RAISE EXCEPTION 'The report has % rows; narrow it down to export it (at most 1,000,000).', v_total USING ERRCODE = 'CA400';
        END IF;
        v_pages := 1; v_page := 1; v_limit := '';
    ELSE
        v_pages := greatest(1, ceil(v_total::numeric / p_page_size))::integer;
        v_page := least(greatest(coalesce(p_page, 1), 1), v_pages);
        v_limit := format('LIMIT %s OFFSET %s', p_page_size, (v_page - 1) * p_page_size);
    END IF;

    IF v_show OR v_n = 0 THEN
        EXECUTE format(
            'SELECT coalesce(jsonb_agg(to_jsonb(t) - ''__n'' ORDER BY t.__n), ''[]''::jsonb)
             FROM (SELECT row_number() OVER (ORDER BY %1$s) AS __n, %2$s %3$s WHERE %4$s ORDER BY %1$s %5$s) t',
            q.order_sql, q.select_sql, q.from_sql, q.where_sql, v_limit)
        INTO v_rows;
    ELSE
        v_rows := '[]'::jsonb;
    END IF;

    -- group headers: one query per level (counts + column summaries); level 1 headers first, then level 2 headers (each list in display order,
    -- level 2 grouped by its level 1 value); a client nests them by path
    FOR v_lvl IN 1 .. v_n LOOP
        v_inner := ''; v_paths := ''; v_ord := '';
        FOR i IN 1 .. v_lvl LOOP
            v_inner := v_inner || format('%s AS o%s, ', q.group_exprs[i], i);
            v_paths := v_paths || CASE WHEN i > 1 THEN ', ' ELSE '' END || replace(q.group_fmts[i], '{v}', 't.o' || i);
            v_ord := v_ord || CASE WHEN i > 1 THEN ', ' ELSE '' END || format('t.o%s %s NULLS LAST', i, q.group_dirs[i]);
        END LOOP;
        EXECUTE format(
            'SELECT coalesce(jsonb_agg(jsonb_build_object(''level'', %1$s, ''path'', jsonb_build_array(%2$s), ''count'', t.n, ''summary'', t.s) ORDER BY %3$s), ''[]''::jsonb)
             FROM (SELECT %4$s count(*)::integer AS n, %5$s AS s %6$s WHERE %7$s GROUP BY %8$s LIMIT 5000) t',
            v_lvl, v_paths, v_ord, v_inner, v_sum, q.from_sql, q.where_sql,
            (SELECT string_agg(g::text, ', ') FROM generate_series(1, v_lvl) g))
        INTO v_level;
        IF v_lvl = 1 THEN
            SELECT coalesce(jsonb_agg(jsonb_build_object('value', h->'path'->0, 'count', h->'count')), '[]'::jsonb)
            INTO v_groups FROM jsonb_array_elements(v_level) h;
        END IF;
        v_headers := v_headers || v_level;
    END LOOP;
    EXECUTE format('SELECT jsonb_build_object(''count'', count(*)::integer, ''summary'', %s) %s WHERE %s', v_sum, q.from_sql, q.where_sql)
    INTO v_grand;

    RETURN ROW(q.columns, q.group_by, CASE WHEN v_n > 0 THEN v_groups END, v_rows, v_total, v_pages, v_page, p_page_size,
               q.groupings, v_headers, v_grand, q.options)::"LATAM_V2".udt_report_run_result;
END;
$$;
