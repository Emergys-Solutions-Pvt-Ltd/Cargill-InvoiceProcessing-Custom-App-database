-- =====================================================================
-- latam_v3.ufn_report_setting - one report builder setting (latam_v3.report_settings), or p_default when it is not set
-- Used by: ufn_report_range, ufn_report_user_week_start, usp_report_options, usp_report_setting_list
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_setting(p_key text, p_default text DEFAULT NULL)
RETURNS text
LANGUAGE sql
STABLE
AS $$
    SELECT coalesce((SELECT s.value FROM latam_v3.report_settings s WHERE s.key = p_key), p_default);
$$;
