-- =====================================================================
-- latam.vw_user_summary - users with their assigned application codes aggregated
-- into a comma separated list, plus the user's team (latam.app_teams). The first nine columns
-- match latam.udt_user_login_result.
-- Used by: usp_user_* functions (password_hash is only selected for login)
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_user_summary AS
SELECT
    u.id,
    u.username,
    u.name,
    u.email,
    u.role,
    u.status,
    u.auth_provider,
    (SELECT string_agg(a.code, ',' ORDER BY a.id)
       FROM latam.app_auth_user_applications ua
       JOIN latam.app_applications a ON a.id = ua.application_id
      WHERE ua.user_id = u.id) AS assigned_apps,
    u.password_hash,
    u.team_id,
    t.name AS team_name
FROM latam.app_auth_users u
LEFT JOIN latam.app_teams t ON t.id = u.team_id;
