-- =====================================================================
-- "LATAM_V2".usp_report_run - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_run(p_module_id uuid, p_user_id uuid, p_report_type text, p_definition jsonb, p_page integer DEFAULT 1, p_page_size integer DEFAULT 50)
 RETURNS "LATAM_V2".udt_report_run_result
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    q        record;
    v_total  integer;
    v_pages  integer;
    v_page   integer;
    v_rows   jsonb;
    v_groups jsonb;
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 5000 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 5000.' USING ERRCODE = 'CA400';
    END IF;
    SELECT * INTO q FROM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, p_report_type, p_definition);

    EXECUTE format('SELECT count(*)::integer %s WHERE %s', q.from_sql, q.where_sql) INTO v_total;
    v_pages := greatest(1, ceil(v_total::numeric / p_page_size))::integer;
    v_page := least(greatest(coalesce(p_page, 1), 1), v_pages);

    EXECUTE format(
        'SELECT coalesce(jsonb_agg(to_jsonb(t) - ''__n'' ORDER BY t.__n), ''[]''::jsonb)
         FROM (SELECT row_number() OVER (ORDER BY %1$s) AS __n, %2$s %3$s WHERE %4$s ORDER BY %1$s LIMIT %5$s OFFSET %6$s) t',
        q.order_sql, q.select_sql, q.from_sql, q.where_sql, p_page_size, (v_page - 1) * p_page_size)
    INTO v_rows;

    IF q.group_expr IS NOT NULL THEN
        EXECUTE format(
            'SELECT coalesce(jsonb_agg(jsonb_build_object(''value'', t.g, ''count'', t.n) ORDER BY t.g NULLS LAST), ''[]''::jsonb)
             FROM (SELECT (%1$s) AS g, count(*)::integer AS n %2$s WHERE %3$s GROUP BY 1 ORDER BY 1 NULLS LAST LIMIT 1000) t',
            q.group_expr, q.from_sql, q.where_sql)
        INTO v_groups;
    END IF;

    RETURN ROW(q.columns, q.group_by, v_groups, v_rows, v_total, v_pages, v_page, p_page_size)::"LATAM_V2".udt_report_run_result;
END;
$function$
;
