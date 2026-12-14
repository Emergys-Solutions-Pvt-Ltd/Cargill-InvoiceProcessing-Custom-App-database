-- =====================================================================
-- "LATAM_V2".usp_user_preferences_get - UI preferences of a user (port of app_auth.usp_user_preferences_get)
-- Request:  p_user_id
-- Response: "LATAM_V2".udt_user_preferences_result: { language?, defaultViews? } rebuilt from
--           application_user.preferred_language / preferred_view (see ufn_user_preferences)
-- Errors:   CA404 unknown or deleted user
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_preferences_get(p_user_id uuid)
RETURNS "LATAM_V2".udt_user_preferences_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_prefs jsonb;
BEGIN
    SELECT "LATAM_V2".ufn_user_preferences(u.preferred_language, u.preferred_view) INTO v_prefs
    FROM "LATAM_V2".application_user u WHERE u.user_id = p_user_id AND u.app_deleted_at IS NULL;
    IF v_prefs IS NULL THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN ROW(v_prefs)::"LATAM_V2".udt_user_preferences_result;
END;
$$;
