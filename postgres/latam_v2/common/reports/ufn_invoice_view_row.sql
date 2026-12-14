-- =====================================================================
-- "LATAM_V2".ufn_invoice_view_row - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_view_row(p_module_id uuid, p_view_id uuid, p_user_id uuid)
 RETURNS "LATAM_V2".udt_invoice_view_result
 LANGUAGE sql
 STABLE
AS $function$
    SELECT v.id, v.name, v.is_public,
           coalesce(v.created_by = p_user_id, false),
           v.definition,
           v.created_by, left(u.user_name, 200)::varchar(200),  -- application_user.user_name is varchar(255); the result type keeps 200
           v.created_at, v.updated_at
    FROM "LATAM_V2".invoice_views v
    LEFT JOIN "LATAM_V2".application_user u ON u.user_id = v.created_by
    WHERE v.id = p_view_id
      AND v.module_id = p_module_id
      AND (v.is_public OR v.created_by = p_user_id);
$function$
;
