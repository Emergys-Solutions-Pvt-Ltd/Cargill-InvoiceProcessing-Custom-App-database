-- =====================================================================
-- "LATAM_V2".usp_application_list - dashboard application tiles (port of app.usp_application_list)
-- Request:  p_codes (application codes GP / sjo / rospbu, case-insensitive), p_filter_by_codes (true = only p_codes)
-- Response: SETOF "LATAM_V2".udt_application_result, order GP, SJO, ROSPBU
--           code = the old application code / module slug (GP, sjo, rospbu), name = app_name,
--           description = NULL (application_master has no description column)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_application_list(
    p_codes           text[]  DEFAULT '{}',
    p_filter_by_codes boolean DEFAULT false
)
RETURNS SETOF "LATAM_V2".udt_application_result
LANGUAGE sql
STABLE
AS $$
    SELECT "LATAM_V2".ufn_module_slug(a.app_code)::varchar(50), a.app_name::varchar(255), NULL::varchar(255)
    FROM "LATAM_V2".application_master a
    WHERE a.is_active AND a.app_deleted_at IS NULL
      AND (NOT coalesce(p_filter_by_codes, false)
           OR upper(a.app_code) IN (SELECT upper(c) FROM unnest(coalesce(p_codes, '{}')) c))
    ORDER BY CASE upper(a.app_code) WHEN 'GP' THEN 1 WHEN 'SJO' THEN 2 WHEN 'ROSPBU' THEN 3 ELSE 4 END, a.app_code;
$$;
