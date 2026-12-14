-- =====================================================================
-- "LATAM_V2".usp_invoice_view_list - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_list(p_module_id uuid, p_user_id uuid)
 RETURNS SETOF "LATAM_V2".udt_invoice_view_result
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    v_default jsonb := "LATAM_V2".ufn_invoice_view_default(p_module_id);
BEGIN
    IF v_default IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN NEXT ROW(NULL::uuid, 'All Invoices'::varchar(100), true, false, v_default,
                    NULL::uuid, NULL::varchar(200), NULL::timestamptz, NULL::timestamptz)::"LATAM_V2".udt_invoice_view_result;

    RETURN QUERY
    SELECT v.id, v.name, v.is_public,
           coalesce(v.created_by = p_user_id, false),
           v.definition,
           v.created_by, left(u.user_name, 200)::varchar(200),  -- application_user.user_name is varchar(255); the result type keeps 200
           v.created_at::timestamptz, v.updated_at::timestamptz
    FROM "LATAM_V2".invoice_views v
    LEFT JOIN "LATAM_V2".application_user u ON u.user_id = v.created_by
    WHERE v.module_id = p_module_id
      AND (v.is_public OR v.created_by = p_user_id)
    ORDER BY (v.created_by IS DISTINCT FROM p_user_id), lower(v.name);
END;
$function$
;
