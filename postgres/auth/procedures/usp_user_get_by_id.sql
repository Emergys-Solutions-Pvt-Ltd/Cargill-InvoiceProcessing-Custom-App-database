-- =====================================================================
-- latam_v3.usp_user_get_by_id - one user (auth middleware reload, Settings detail)
-- Request:  p_user_id; p_active_only = true returns nothing for suspended users
-- Response: SETOF latam_v3.udt_user_result (no rows when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_user_get_by_id(
    p_user_id       uuid,
    p_active_only   boolean DEFAULT false
)
RETURNS SETOF latam_v3.udt_user_result
LANGUAGE sql
STABLE
AS $$
    SELECT id, username, name, email, role, status, auth_provider, assigned_apps, team_id, team_name
    FROM latam_v3.vw_user_summary
    WHERE id = p_user_id
      AND (NOT p_active_only OR status = 'Active');
$$;
