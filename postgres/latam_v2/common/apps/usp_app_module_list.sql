-- =====================================================================
-- "LATAM_V2".usp_app_module_list - every active app module (new: the backend's apps.dal listAppModules;
-- it never existed in the old schema). One module per active application_master row (see README).
-- Request:  (none)
-- Response: SETOF "LATAM_V2".udt_app_module_result, ordered by application (GP, SJO, ROSPBU), then name
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_app_module_list()
RETURNS SETOF "LATAM_V2".udt_app_module_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.app_id,
           "LATAM_V2".ufn_module_slug(a.app_code),
           a.app_name::varchar(255),
           upper(a.app_code)::varchar(30),
           a.app_id,
           "LATAM_V2".ufn_module_slug(a.app_code)::varchar(50),
           "LATAM_V2".ufn_module_schema(a.app_code)
    FROM "LATAM_V2".application_master a
    WHERE a.is_active AND a.app_deleted_at IS NULL
    ORDER BY CASE upper(a.app_code) WHEN 'GP' THEN 1 WHEN 'SJO' THEN 2 WHEN 'ROSPBU' THEN 3 ELSE 4 END, a.app_name;
$$;
