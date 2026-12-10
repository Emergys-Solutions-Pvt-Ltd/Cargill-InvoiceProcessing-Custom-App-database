-- =====================================================================
-- "LATAM_V2".ufn_report_row - one report as p_user_id sees it ("LATAM_V2".udt_report_result), or NULL when the
-- report does not exist in p_module_id or the user may not see it (private report of someone else).
-- Used by usp_report_get / usp_report_create / usp_report_update / usp_report_subscribe / usp_report_delete.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_row(p_module_id uuid, p_report_id uuid, p_user_id uuid)
RETURNS "LATAM_V2".udt_report_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.id, r.name, r.description, r.is_public,
           coalesce(r.created_by = p_user_id, false),
           r.report_type, r.definition,
           r.created_by, u.name,
           r.created_at, r.updated_at,
           EXISTS (SELECT 1 FROM "LATAM_V2".report_subscriptions rs WHERE rs.report_id = r.id AND rs.user_id = p_user_id),
           (SELECT rv.viewed_at FROM "LATAM_V2".report_views rv WHERE rv.report_id = r.id AND rv.user_id = p_user_id)
    FROM "LATAM_V2".reports r
    LEFT JOIN app_auth.users u ON u.id = r.created_by
    WHERE r.id = p_report_id
      AND r.module_id = p_module_id
      AND (r.is_public OR r.created_by = p_user_id);
$$;
