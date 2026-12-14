-- =====================================================================
-- "LATAM_V2".usp_app_module_get_by_slug - the module behind a route's :appId (port of app.usp_app_module_get_by_slug)
-- Module = application_master row: module_id = application_id = app_id, slug = ufn_module_slug (GP | sjo | rospbu,
-- exact match as before), invoice_prefix = app_code, application_code = old code (= slug),
-- db_schema = backend AppSchema (gpp | sjo | rospbu).
-- Request:  p_slug
-- Response: SETOF "LATAM_V2".udt_app_module_result (0 rows: unknown or inactive)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_app_module_get_by_slug(p_slug text)
RETURNS SETOF "LATAM_V2".udt_app_module_result
LANGUAGE sql
STABLE
AS $$
    SELECT m.* FROM "LATAM_V2".usp_app_module_list() m WHERE m.slug = p_slug;
$$;
