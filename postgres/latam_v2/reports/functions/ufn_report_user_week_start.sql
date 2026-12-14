-- =====================================================================
-- latam_v3.ufn_report_user_week_start - the first day of the week of a user: 0 = Sunday ... 6 = Saturday
-- Like Salesforce (the week starts by the user's locale): latam_v3.app_auth_users.preferences->>'language' picks the setting
-- 'week_start.<language>' (seeded: en = Sunday, es = Monday); no language / no such setting = 'default_week_start' (Monday).
-- p_user_id NULL = the default. Used by: ufn_report_build, ufn_report_condition callers, usp_report_options, usp_report_range_list
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_user_week_start(p_user_id uuid)
RETURNS integer
LANGUAGE sql
STABLE
AS $$
    SELECT coalesce(
        (SELECT nullif(latam_v3.ufn_report_setting('week_start.' || lower(split_part(replace(u.preferences->>'language', '_', '-'), '-', 1))), '')::integer
         FROM latam_v3.app_auth_users u WHERE u.id = p_user_id),
        latam_v3.ufn_report_setting('default_week_start', '1')::integer);
$$;
