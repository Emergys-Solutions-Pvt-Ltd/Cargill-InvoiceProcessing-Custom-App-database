-- =====================================================================
-- app.usp_workflow_config_set_active - activate / deactivate (soft delete) a workflow configuration row
-- Request:  p_app, p_entity (team | process | role | state | transition | field_access), p_id (row id;
--           for process: the process id that usp_application_process_list returns, H-OR-DB-001 / B2 REQUEST 3;
--           the application_processes link id is still accepted),
--           p_is_active, p_user_id
-- Response: app.udt_row_count_result (1)
-- Errors:   CA400 unknown entity, CA404 application / row not found
-- Rows are never deleted: history and audit keep pointing at them.
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_workflow_config_set_active(p_app text, p_entity text, p_id uuid, p_is_active boolean, p_user_id uuid)
RETURNS app.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   uuid := (app.ufn_workflow_app_resolve(p_app)).id;
    v_table text := CASE lower(btrim(p_entity))
                        WHEN 'team'         THEN 'application_teams'
                        WHEN 'process'      THEN 'application_processes'
                        WHEN 'role'         THEN 'workflow_roles'
                        WHEN 'state'        THEN 'workflow_states'
                        WHEN 'transition'   THEN 'workflow_transitions'
                        WHEN 'field_access' THEN 'field_access_rules'
                    END;
    v_rows  integer;
BEGIN
    IF v_table IS NULL THEN
        RAISE EXCEPTION 'Entity must be team, process, role, state, transition or field_access.' USING ERRCODE = 'CA400';
    END IF;
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_table = 'application_processes' THEN
        UPDATE app.application_processes SET is_active = coalesce(p_is_active, false), updated_by = p_user_id, updated_at = now()
        WHERE application_id = v_app AND (process_id = p_id OR id = p_id);
    ELSE
        EXECUTE format('UPDATE app.%I SET is_active = $1, updated_by = $2, updated_at = now() WHERE id = $3 AND application_id = $4', v_table)
            USING coalesce(p_is_active, false), p_user_id, p_id, v_app;
    END IF;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'Not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN ROW(v_rows)::app.udt_row_count_result;
END;
$$;
