-- =====================================================================
-- latam_v3.ufn_workflow_initial_status - the status a NEW invoice of an application starts in (H-OR-DB-001, B2 REQUEST 1)
-- Request:  p_application_id, p_status (asked for; NULL = not given)
-- Response: the matching initial status code (latam_v3.app_workflow_states kind STATUS, is_initial, active; case-insensitive),
--           the first initial status by sort_order when p_status is NULL, NULL when p_status is not an initial status.
-- Callers check latam_v3.ufn_workflow_has_initial_status first: an application without initial states keeps its old rule.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_initial_status(p_application_id uuid, p_status text)
RETURNS varchar(60)
LANGUAGE sql
STABLE
AS $$
    SELECT s.status_code
    FROM latam_v3.app_workflow_states s
    WHERE s.application_id = p_application_id AND s.kind = 'STATUS' AND s.is_initial AND s.is_active
      AND (p_status IS NULL OR lower(s.status_code) = lower(btrim(p_status)))
    ORDER BY s.sort_order, s.status_code
    LIMIT 1;
$$;
