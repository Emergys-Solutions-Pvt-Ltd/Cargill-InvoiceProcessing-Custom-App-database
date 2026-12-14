-- =====================================================================
-- latam_v3.usp_sync_job_get - one job of an integration (job detail, per-profile stats)
-- Request:  p_integration_id, p_job_id
-- Response: SETOF latam_v3.udt_sync_job_result (no row when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_sync_job_get(p_integration_id uuid, p_job_id uuid)
RETURNS SETOF latam_v3.udt_sync_job_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.*
    FROM latam_v3.app_integration_sync_jobs j
    CROSS JOIN LATERAL latam_v3.ufn_sync_job_row(j.id) r
    WHERE j.id = p_job_id AND j.integration_id = p_integration_id;
$$;
