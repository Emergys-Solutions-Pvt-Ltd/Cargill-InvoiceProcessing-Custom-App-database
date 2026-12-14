-- =====================================================================
-- latam_v3.usp_application_process_save - link a process / invoice type (Configuration > Processes) to an application
-- Request:  p_app, p_process_id, p_sort_order, p_user_id. Re-linking an inactive link re-activates it.
-- Response: SETOF latam_v3.udt_application_process_result - the linked process
-- Errors:   CA400 unknown / inactive process, CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_application_process_save(p_app text, p_process_id uuid, p_sort_order integer, p_user_id uuid)
RETURNS SETOF latam_v3.udt_application_process_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_processes WHERE id = p_process_id AND is_active) THEN
        RAISE EXCEPTION 'Choose an active process.' USING ERRCODE = 'CA400';
    END IF;
    INSERT INTO latam_v3.app_application_processes (application_id, process_id, sort_order, created_by, updated_by)
    VALUES (v_app.id, p_process_id, coalesce(p_sort_order, 0), p_user_id, p_user_id)
    ON CONFLICT (application_id, process_id)
    DO UPDATE SET sort_order = EXCLUDED.sort_order, is_active = true, updated_by = EXCLUDED.updated_by, updated_at = now();
    RETURN QUERY SELECT * FROM latam_v3.usp_application_process_list(v_app.code, true) p WHERE p.id = p_process_id;
END;
$$;
