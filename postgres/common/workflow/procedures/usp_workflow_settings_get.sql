-- =====================================================================
-- latam_v3.usp_workflow_settings_get - workflow settings of an application, incl. the config cache key
-- Request:  p_app (application code or module slug)
-- Response: latam_v3.udt_workflow_settings_result (access_version 1 / always_offer_current_status true when no row yet)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_settings_get(p_app text)
RETURNS latam_v3.udt_workflow_settings_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.id, a.code, coalesce(ws.access_version, 1), coalesce(ws.always_offer_current_status, true)
    FROM latam_v3.ufn_workflow_app_resolve(p_app) a
    LEFT JOIN latam_v3.app_workflow_settings ws ON ws.application_id = a.id;
$$;
