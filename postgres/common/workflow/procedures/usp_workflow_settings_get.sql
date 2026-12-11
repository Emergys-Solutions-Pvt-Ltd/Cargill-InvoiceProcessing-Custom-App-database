-- =====================================================================
-- app.usp_workflow_settings_get - workflow settings of an application, incl. the config cache key
-- Request:  p_app (application code or module slug)
-- Response: app.udt_workflow_settings_result (access_version 1 / always_offer_current_status true when no row yet)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_workflow_settings_get(p_app text)
RETURNS app.udt_workflow_settings_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.id, a.code, coalesce(ws.access_version, 1), coalesce(ws.always_offer_current_status, true)
    FROM app.ufn_workflow_app_resolve(p_app) a
    LEFT JOIN app.workflow_settings ws ON ws.application_id = a.id;
$$;
