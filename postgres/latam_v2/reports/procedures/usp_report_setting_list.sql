-- =====================================================================
-- "LATAM_V2".usp_report_setting_list - the report builder settings (fiscal year start month, week start per language)
-- Request:  none
-- Response: SETOF "LATAM_V2".udt_report_setting_result (key order). Unset ones show their defaults.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_setting_list()
RETURNS SETOF "LATAM_V2".udt_report_setting_result
LANGUAGE sql
STABLE
AS $$
    SELECT k.key, "LATAM_V2".ufn_report_setting(k.key, k.def), coalesce(s.description, k.descr)
    FROM (
        SELECT 'fiscal_year_start_month' AS key, '1' AS def, 'First month (1-12) of the fiscal year; 1 = fiscal year is the calendar year' AS descr
        UNION ALL SELECT 'default_week_start', '1', 'First day of the week (0 = Sunday ... 6) for users without a language preference'
        UNION ALL SELECT s2.key, s2.value, s2.description FROM "LATAM_V2".report_settings s2 WHERE s2.key LIKE 'week\_start.%'
    ) k
    LEFT JOIN "LATAM_V2".report_settings s ON s.key = k.key
    ORDER BY k.key;
$$;
