-- =====================================================================
-- latam_v3.usp_user_preferences_update - changes some of the signed-in user's UI preferences
-- Only the keys sent change:
--   "language":     "en" | "es"
--   "defaultViews": { "<app module slug>": "<view id>" | null }   null forgets that module's view ("All Invoices")
-- Request:  p_user_id, p_changes (jsonb object with the keys above)
-- Response: latam_v3.udt_user_preferences_result (all preferences after the change)
-- Errors:   CA400 unknown key, bad language, unknown app module, view id not a uuid, CA404 user not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_user_preferences_update(
    p_user_id  uuid,
    p_changes  jsonb
)
RETURNS latam_v3.udt_user_preferences_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_changes  jsonb := coalesce(p_changes, '{}'::jsonb);
    v_prefs    jsonb;
    v_views    jsonb;
    v_key      text;
    v_entry    record;
BEGIN
    SELECT u.preferences INTO v_prefs FROM latam_v3.app_auth_users u WHERE u.id = p_user_id FOR UPDATE;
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

    IF v_changes ? 'language' THEN
        IF coalesce(v_changes->>'language', '') NOT IN ('en', 'es') THEN
            RAISE EXCEPTION 'Language must be en or es.' USING ERRCODE = 'CA400';
        END IF;
        v_prefs := v_prefs || jsonb_build_object('language', v_changes->>'language');
    END IF;

    IF v_changes ? 'defaultViews' THEN
        IF jsonb_typeof(v_changes->'defaultViews') <> 'object' THEN
            RAISE EXCEPTION 'defaultViews must be an object of app module slug to view id.' USING ERRCODE = 'CA400';
        END IF;
        v_views := CASE WHEN jsonb_typeof(v_prefs->'defaultViews') = 'object' THEN v_prefs->'defaultViews' ELSE '{}'::jsonb END;
        FOR v_entry IN SELECT e.key, e.value FROM jsonb_each(v_changes->'defaultViews') e LOOP
            IF NOT EXISTS (SELECT 1 FROM latam_v3.app_modules m WHERE m.slug = v_entry.key) THEN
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
        v_prefs := v_prefs || jsonb_build_object('defaultViews', v_views);
    END IF;

    UPDATE latam_v3.app_auth_users SET preferences = v_prefs, updated_at = now() WHERE id = p_user_id;
    RETURN ROW(v_prefs)::latam_v3.udt_user_preferences_result;
END;
$$;
