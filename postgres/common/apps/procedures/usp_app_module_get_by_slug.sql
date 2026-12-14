-- =====================================================================
-- latam_v3.usp_app_module_get_by_slug - resolves a UI route slug (/app/:appId) to its module
-- and parent application; used for every /apps/:appId route access check.
-- Request:  p_slug, e.g. 'gp-tool'
-- Response: SETOF latam_v3.udt_app_module_result (no rows when the slug is unknown or inactive)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_app_module_get_by_slug(p_slug text)
RETURNS SETOF latam_v3.udt_app_module_result
LANGUAGE sql
STABLE
AS $$
    SELECT m.id, m.slug, m.name, m.invoice_prefix, a.id, a.code, a.db_schema
    FROM latam_v3.app_modules m
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE m.slug = p_slug AND m.is_active AND a.is_active;
$$;
