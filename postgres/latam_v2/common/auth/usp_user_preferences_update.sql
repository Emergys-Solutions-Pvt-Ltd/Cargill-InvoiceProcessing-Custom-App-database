-- =====================================================================
-- "LATAM_V2".usp_user_preferences_update - changes some UI preferences (port of app_auth.usp_user_preferences_update)
-- Request:  p_user_id, p_changes jsonb { language?: 'en'|'es', defaultViews?: { <module slug>: <view uuid> | null } }
--           Only the keys sent change; a null view forgets that module's view.
-- Response: "LATAM_V2".udt_user_preferences_result (every preference after the change)
-- Stored in application_user.preferred_language and application_user.preferred_view (format: see ufn_user_preferences).
-- Errors:   CA400 unknown key / module, bad language, bad view id; CA404 unknown or deleted user
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_preferences_update(p_user_id uuid, p_changes jsonb)
RETURNS "LATAM_V2".udt_user_preferences_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_changes  jsonb := coalesce(p_changes, '{}'::jsonb);
    v_prefs    jsonb;
    v_language text;
    v_views    jsonb;
    v_key      text;
    v_entry    record;
BEGIN
    SELECT "LATAM_V2".ufn_user_preferences(u.preferred_language, u.preferred_view) INTO v_prefs
    FROM "LATAM_V2".application_user u WHERE u.user_id = p_user_id AND u.app_deleted_at IS NULL FOR UPDATE;
    IF v_prefs IS NULL THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;
    IF jsonb_typeof(v_changes) <> 'object' THEN
        RAISE EXCEPTION 'Preferences must be an object.' USING ERRCODE = 'CA400';
    END IF;
    FOR v_key IN SELECT jsonb_object_keys(v_changes) LOOP
        IF v_key NOT IN ('language', 'defaultViews') THEN
            RAISE EXCEPTION 'Unknown preference ''%''.', v_key USING ERRCODE = 'CA400';
        END IF;
    END LOOP;

    v_language := v_prefs ->> 'language';
    IF v_changes ? 'language' THEN
        IF coalesce(v_changes->>'language', '') NOT IN ('en', 'es') THEN
            RAISE EXCEPTION 'Language must be en or es.' USING ERRCODE = 'CA400';
        END IF;
        v_language := v_changes->>'language';
    END IF;

    v_views := coalesce(v_prefs -> 'defaultViews', '{}'::jsonb);
    IF v_changes ? 'defaultViews' THEN
        IF jsonb_typeof(v_changes->'defaultViews') <> 'object' THEN
            RAISE EXCEPTION 'defaultViews must be an object of app module slug to view id.' USING ERRCODE = 'CA400';
        END IF;
        FOR v_entry IN SELECT e.key, e.value FROM jsonb_each(v_changes->'defaultViews') e LOOP
            IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master a
                           WHERE a.is_active AND a.app_deleted_at IS NULL
                             AND upper(a.app_code) IN ('GP', 'SJO', 'ROSPBU')
                             AND "LATAM_V2".ufn_module_slug(a.app_code) = v_entry.key) THEN
                RAISE EXCEPTION 'Unknown app module ''%''.', v_entry.key USING ERRCODE = 'CA400';
            END IF;
            IF jsonb_typeof(v_entry.value) = 'null' THEN
                v_views := v_views - v_entry.key;
            ELSIF jsonb_typeof(v_entry.value) = 'string'
                  AND (v_entry.value #>> '{}') ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
                v_views := v_views || jsonb_build_object(v_entry.key, lower(v_entry.value #>> '{}'));
            ELSE
                RAISE EXCEPTION 'The view of ''%'' must be a view id or null.', v_entry.key USING ERRCODE = 'CA400';
            END IF;
        END LOOP;
    END IF;

    UPDATE "LATAM_V2".application_user
       SET preferred_language = v_language,
           preferred_view     = "LATAM_V2".ufn_user_default_views_encode(v_views)
     WHERE user_id = p_user_id
    RETURNING "LATAM_V2".ufn_user_preferences(preferred_language, preferred_view) INTO v_prefs;
    RETURN ROW(v_prefs)::"LATAM_V2".udt_user_preferences_result;
END;
$$;
