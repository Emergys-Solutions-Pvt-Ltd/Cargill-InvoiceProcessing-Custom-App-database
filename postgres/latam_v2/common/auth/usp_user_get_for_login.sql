-- =====================================================================
-- "LATAM_V2".usp_user_get_for_login - the user signing in, by email (port of app_auth.usp_user_get_for_login)
-- Request:  p_login (email; the old short username no longer exists: username = email)
-- Response: SETOF "LATAM_V2".udt_user_login_result (0 or 1 row; password_hash always NULL)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_get_for_login(p_login text)
RETURNS SETOF "LATAM_V2".udt_user_login_result
LANGUAGE sql
STABLE
AS $$
    SELECT v.id, v.username, v.name, v.email, v.role, v.status, v.auth_provider, v.assigned_apps, v.password_hash
    FROM "LATAM_V2".vw_user_summary v
    WHERE lower(v.email) = lower(btrim(p_login))
    LIMIT 1;
$$;
