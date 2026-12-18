-- =====================================================================
-- latam_v3.ufn_workflow_has_initial_status - true when the application has at least one active initial status
-- (H-OR-DB-001: invoice create uses latam_v3.ufn_workflow_initial_status only when this is true)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_has_initial_status(p_application_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
AS $$
    SELECT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states s
                   WHERE s.application_id = p_application_id AND s.kind = 'STATUS' AND s.is_initial AND s.is_active);
$$;
