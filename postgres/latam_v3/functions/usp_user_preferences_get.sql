-- =====================================================================
-- latam_v3.usp_user_preferences_get - the signed-in user's UI preferences (language, last invoice list view per app)
-- Request:  p_user_id
-- Response: latam_v3.udt_user_preferences_result
-- Errors:   CA404 user not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_user_preferences_get(
    p_user_id  uuid
)
RETURNS latam_v3.udt_user_preferences_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_prefs  jsonb;
BEGIN
    SELECT u.preferences INTO v_prefs FROM latam_v3.app_auth_users u WHERE u.id = p_user_id;
    IF v_prefs IS NULL THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN ROW(v_prefs)::latam_v3.udt_user_preferences_result;
END;
$$;
