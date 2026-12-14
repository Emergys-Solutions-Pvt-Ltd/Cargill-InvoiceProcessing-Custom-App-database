-- =====================================================================
-- "LATAM_V2".usp_invoice_view_run - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_run(p_module_id uuid, p_user_id uuid, p_view_id uuid DEFAULT NULL::uuid, p_search text DEFAULT NULL::text, p_sort_by text DEFAULT NULL::text, p_sort_dir text DEFAULT 'asc'::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 10)
 RETURNS "LATAM_V2".udt_report_run_result
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    v_def  jsonb;
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 200 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 200.' USING ERRCODE = 'CA400';
    END IF;
    IF p_view_id IS NULL THEN
        v_def := "LATAM_V2".ufn_invoice_view_default(p_module_id);
        IF v_def IS NULL THEN
            RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
        END IF;
    ELSE
        v_def := ("LATAM_V2".ufn_invoice_view_row(p_module_id, p_view_id, p_user_id)).definition;
        IF v_def IS NULL THEN
            RAISE EXCEPTION 'View not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;

    IF NOT (v_def->'columns') ? 'invoice_code' THEN
        v_def := jsonb_set(v_def, '{columns}', '["invoice_code"]'::jsonb || (v_def->'columns'));
    END IF;
    v_def := (v_def - 'groupBy') || jsonb_build_object('search', nullif(btrim(coalesce(p_search, '')), ''));
    IF nullif(btrim(p_sort_by), '') IS NOT NULL THEN
        v_def := v_def || jsonb_build_object('sortBy', btrim(p_sort_by), 'sortDir', coalesce(nullif(btrim(p_sort_dir), ''), 'asc'));
    END IF;

    RETURN "LATAM_V2".usp_report_run(p_module_id, p_user_id, 'INVOICES', v_def, p_page, p_page_size);
END;
$function$
;
