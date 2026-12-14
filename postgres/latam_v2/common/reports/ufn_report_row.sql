-- =====================================================================
-- "LATAM_V2".ufn_report_row - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_row(p_module_id uuid, p_report_id uuid, p_user_id uuid)
 RETURNS "LATAM_V2".udt_report_result
 LANGUAGE sql
 STABLE
AS $function$
    SELECT r.id, r.name, r.description, r.is_public,
           coalesce(r.created_by = p_user_id, false),
           r.report_type, r.definition,
           r.created_by, left(u.user_name, 200)::varchar(200),  -- application_user.user_name is varchar(255); the result type keeps 200
           r.created_at, r.updated_at,
           EXISTS (SELECT 1 FROM "LATAM_V2".report_subscriptions rs WHERE rs.report_id = r.id AND rs.user_id = p_user_id),
           (SELECT rv.viewed_at FROM "LATAM_V2".report_views rv WHERE rv.report_id = r.id AND rv.user_id = p_user_id)
    FROM "LATAM_V2".reports r
    LEFT JOIN "LATAM_V2".application_user u ON u.user_id = r.created_by
    WHERE r.id = p_report_id
      AND r.module_id = p_module_id
      AND (r.is_public OR r.created_by = p_user_id);
$function$
;
