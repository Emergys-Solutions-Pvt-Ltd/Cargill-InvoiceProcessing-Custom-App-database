-- =====================================================================
-- "LATAM_V2".usp_report_setting_save - change one report builder setting (Admin only)
-- Request:  p_user_id (an Admin), p_key: fiscal_year_start_month (1-12) | default_week_start (0-6) | week_start.<language> (0-6;
--           <language> = the code of users.preferences.language, e.g. en, es), p_value
-- Response: "LATAM_V2".udt_report_setting_result
-- Errors:   CA400 unknown key / invalid value, CA409 the user is not an Admin
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_setting_save(p_user_id uuid, p_key text, p_value text)
RETURNS "LATAM_V2".udt_report_setting_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_key text := lower(btrim(coalesce(p_key, '')));
    v_val text := btrim(coalesce(p_value, ''));
    v_n   integer;
    v_row "LATAM_V2".udt_report_setting_result;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM app_auth.users u WHERE u.id = p_user_id AND u.role = 'Admin') THEN
        RAISE EXCEPTION 'Only an Admin may change the report settings.' USING ERRCODE = 'CA409';
    END IF;
    IF v_key NOT IN ('fiscal_year_start_month', 'default_week_start') AND v_key !~ '^week_start\.[a-z]{2}$' THEN
        RAISE EXCEPTION 'Unknown report setting ''%''.', v_key USING ERRCODE = 'CA400';
    END IF;
    IF v_val !~ '^[0-9]{1,2}$' THEN
        RAISE EXCEPTION 'The value of % must be a whole number.', v_key USING ERRCODE = 'CA400';
    END IF;
    v_n := v_val::integer;
    IF v_key = 'fiscal_year_start_month' AND v_n NOT BETWEEN 1 AND 12 THEN
        RAISE EXCEPTION 'The fiscal year start month must be between 1 and 12.' USING ERRCODE = 'CA400';
    ELSIF v_key <> 'fiscal_year_start_month' AND v_n NOT BETWEEN 0 AND 6 THEN
        RAISE EXCEPTION 'The week start must be between 0 (Sunday) and 6 (Saturday).' USING ERRCODE = 'CA400';
    END IF;
    INSERT INTO "LATAM_V2".report_settings (key, value, updated_by, updated_at) VALUES (v_key, v_n::text, p_user_id, now())
    ON CONFLICT (key) DO UPDATE SET value = EXCLUDED.value, updated_by = EXCLUDED.updated_by, updated_at = now();
    SELECT s.key, s.value, s.description INTO v_row FROM "LATAM_V2".report_settings s WHERE s.key = v_key;
    RETURN v_row;
END;
$$;
