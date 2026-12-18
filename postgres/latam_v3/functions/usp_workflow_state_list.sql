-- =====================================================================
-- latam_v3.usp_workflow_state_list - statuses (and GP stages) enabled for an application
-- Request:  p_app, p_kind (STATUS / STAGE / NULL = both), p_include_inactive (default false)
-- Response: SETOF latam_v3.udt_workflow_state_result, by kind, sort_order, code
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_state_list(p_app text, p_kind text DEFAULT NULL, p_include_inactive boolean DEFAULT false)
RETURNS SETOF latam_v3.udt_workflow_state_result
LANGUAGE sql
STABLE
AS $$
    SELECT s.id, s.status_code, st.name, s.kind, s.is_initial, s.is_closed, s.default_owner_team_id, t.name,
           coalesce(s.color, st.color), s.sort_order, s.is_active
    FROM latam_v3.app_workflow_states s
    JOIN latam_v3.app_statuses st ON st.code = s.status_code
    LEFT JOIN latam_v3.app_teams t ON t.id = s.default_owner_team_id
    WHERE s.application_id = (latam_v3.ufn_workflow_app_resolve(p_app)).id
      AND (p_kind IS NULL OR s.kind = upper(p_kind))
      AND (coalesce(p_include_inactive, false) OR s.is_active)
    ORDER BY s.kind DESC, s.sort_order, s.status_code;
$$;
