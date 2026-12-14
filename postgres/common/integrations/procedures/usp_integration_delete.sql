-- =====================================================================
-- latam_v3.usp_integration_delete - delete an integration, its profiles and its job history
-- Request:  p_integration_id
-- Response: latam_v3.udt_row_count_result
-- Behaviour: imported invoices are kept; their invoice_external_refs keep source_system and
--            external_key (integration / profile / job links are cleared).
-- Errors:   CA404 not found, CA409 a synchronization is running
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_integration_delete(p_integration_id uuid)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows      integer;
    v_schema    text;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_integrations WHERE id = p_integration_id) THEN
        RAISE EXCEPTION 'Integration not found.' USING ERRCODE = 'CA404';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_integration_sync_jobs WHERE integration_id = p_integration_id AND status = 'running') THEN
        RAISE EXCEPTION 'A synchronization is running. Cancel it and wait for it to stop before deleting.' USING ERRCODE = 'CA409';
    END IF;

    -- Imported invoices keep their source link but lose the integration / profile / job links. Done
    -- explicitly (not left to the ON DELETE SET NULL actions, whose firing order is not guaranteed).
    FOR v_schema IN SELECT DISTINCT db_schema FROM latam_v3.app_applications WHERE db_schema IS NOT NULL
    LOOP
        EXECUTE format('UPDATE latam_v3.%I SET integration_id = NULL, profile_id = NULL,
                               first_job_id = NULL, last_job_id = NULL
                        WHERE integration_id = $1
                           OR profile_id IN (SELECT id FROM latam_v3.app_integration_profiles WHERE integration_id = $1)', v_schema || '_invoice_external_refs')
            USING p_integration_id;
    END LOOP;

    UPDATE latam_v3.app_integrations SET last_job_id = NULL WHERE id = p_integration_id;
    DELETE FROM latam_v3.app_integrations WHERE id = p_integration_id;   -- profiles, jobs, errors cascade
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
