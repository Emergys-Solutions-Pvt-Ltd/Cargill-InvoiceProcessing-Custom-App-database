-- =====================================================================
-- "LATAM_V2".ufn_module_slug - the UI route slug (/app/:appId) of an application_master code.
-- LATAM_V2 has no app_modules table: one module per application (GP -> 'GP', SJO -> 'sjo', ROSPBU -> 'rospbu').
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_module_slug(p_app_code text)
RETURNS varchar(100)
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE upper(p_app_code) WHEN 'GP' THEN 'GP' WHEN 'SJO' THEN 'sjo' WHEN 'ROSPBU' THEN 'rospbu'
                                  ELSE lower(p_app_code) END::varchar(100);
$$;
