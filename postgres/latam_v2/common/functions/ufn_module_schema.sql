-- =====================================================================
-- "LATAM_V2".ufn_module_schema - the backend's AppSchema key of an application_master code
-- ('gpp' | 'sjo' | 'rospbu'); also the prefix of the BU's objects ('gp' for gpp).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_module_schema(p_app_code text)
RETURNS varchar(63)
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE upper(p_app_code) WHEN 'GP' THEN 'gpp' WHEN 'SJO' THEN 'sjo' WHEN 'ROSPBU' THEN 'rospbu' END::varchar(63);
$$;
