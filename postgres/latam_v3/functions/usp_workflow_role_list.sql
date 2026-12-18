-- =====================================================================
-- latam_v3.usp_workflow_role_list - workflow roles of an application
-- Request:  p_app, p_include_inactive (default false)
-- Response: SETOF latam_v3.udt_workflow_role_result, by precedence then code
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_role_list(p_app text, p_include_inactive boolean DEFAULT false)
RETURNS SETOF latam_v3.udt_workflow_role_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.id, r.code, r.name, r.role_kind, r.team_id, t.name, r.assignee_source, r.precedence,
           r.inherits_owner_team_rules, r.is_active
    FROM latam_v3.app_workflow_roles r
    LEFT JOIN latam_v3.app_teams t ON t.id = r.team_id
    WHERE r.application_id = (latam_v3.ufn_workflow_app_resolve(p_app)).id
      AND (coalesce(p_include_inactive, false) OR r.is_active)
    ORDER BY r.precedence, r.code;
$$;
