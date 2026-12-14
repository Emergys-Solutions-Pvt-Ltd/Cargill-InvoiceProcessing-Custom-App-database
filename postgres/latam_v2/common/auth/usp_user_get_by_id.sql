-- =====================================================================
-- "LATAM_V2".usp_user_get_by_id - one user (port of app_auth.usp_user_get_by_id)
-- Request:  p_user_id, p_active_only (true = only an Active user; used to validate a session)
-- Response: SETOF "LATAM_V2".udt_user_result (0 rows when unknown, soft-deleted or - with p_active_only - suspended)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_get_by_id(p_user_id uuid, p_active_only boolean DEFAULT false)
RETURNS SETOF "LATAM_V2".udt_user_result
LANGUAGE sql
STABLE
AS $$
    SELECT v.id, v.username, v.name, v.email, v.role, v.status, v.auth_provider, v.assigned_apps, v.team_id, v.team_name
    FROM "LATAM_V2".vw_user_summary v
    WHERE v.id = p_user_id
      AND (NOT coalesce(p_active_only, false) OR v.status = 'Active');
$$;
