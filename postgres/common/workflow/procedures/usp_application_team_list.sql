-- =====================================================================
-- latam_v3.usp_application_team_list - teams taking part in an application's workflow
-- Request:  p_app, p_include_inactive (default false)
-- Response: SETOF latam_v3.udt_application_team_result, by sort_order then name
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_application_team_list(p_app text, p_include_inactive boolean DEFAULT false)
RETURNS SETOF latam_v3.udt_application_team_result
LANGUAGE sql
STABLE
AS $$
    SELECT at.id, t.id, t.code, t.name, at.team_type, at.sort_order, at.is_active
    FROM latam_v3.app_application_teams at
    JOIN latam_v3.app_teams t ON t.id = at.team_id
    WHERE at.application_id = (latam_v3.ufn_workflow_app_resolve(p_app)).id
      AND (coalesce(p_include_inactive, false) OR at.is_active)
    ORDER BY at.sort_order, t.name;
$$;
