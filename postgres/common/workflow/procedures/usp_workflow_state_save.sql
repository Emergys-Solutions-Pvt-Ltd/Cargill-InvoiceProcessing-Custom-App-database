-- =====================================================================
-- latam_v3.usp_workflow_state_save - enable a status (or GP stage) for an application, or update it
-- Request:  p_app, p_state jsonb (latam_v3.udt_workflow_state_input; id NULL = create; status_code must exist in
--           Configuration > Statuses, case-insensitive; keys left out keep their value on update), p_user_id
-- Response: latam_v3.udt_workflow_state_result
-- Errors:   CA400 unknown status code / invalid kind / unknown team, CA404 application / state not found,
--           CA409 status already enabled with this kind
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_state_save(p_app text, p_state jsonb, p_user_id uuid)
RETURNS latam_v3.udt_workflow_state_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_base  latam_v3.udt_workflow_state_input;
    v_in    latam_v3.udt_workflow_state_input;
    v_id    uuid := nullif(p_state ->> 'id', '')::uuid;
    v_code  varchar(60);
    v_res   latam_v3.udt_workflow_state_result;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, status_code, kind, is_initial, is_closed, default_owner_team_id, color, sort_order, is_active INTO v_base
        FROM latam_v3.app_workflow_states WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Status not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_state, '{}'::jsonb));
    v_in.kind := upper(coalesce(v_in.kind, 'STATUS'));

    SELECT code INTO v_code FROM latam_v3.app_statuses WHERE lower(code) = lower(btrim(v_in.status_code));
    IF v_code IS NULL THEN
        RAISE EXCEPTION 'Unknown status ''%''. Add it under Configuration > Statuses first.', coalesce(v_in.status_code, '') USING ERRCODE = 'CA400';
    END IF;
    IF v_in.kind NOT IN ('STATUS', 'STAGE') THEN
        RAISE EXCEPTION 'Kind must be STATUS or STAGE.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.default_owner_team_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = v_in.default_owner_team_id) THEN
        RAISE EXCEPTION 'Unknown team.' USING ERRCODE = 'CA400';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE application_id = v_app.id AND kind = v_in.kind AND status_code = v_code AND id IS DISTINCT FROM v_id) THEN
        RAISE EXCEPTION 'Status % is already enabled for this application.', v_code USING ERRCODE = 'CA409';
    END IF;

    IF v_id IS NULL THEN
        INSERT INTO latam_v3.app_workflow_states (application_id, status_code, kind, is_initial, is_closed, default_owner_team_id, color,
                                         sort_order, is_active, created_by, updated_by)
        VALUES (v_app.id, v_code, v_in.kind, coalesce(v_in.is_initial, false), coalesce(v_in.is_closed, false),
                v_in.default_owner_team_id, v_in.color, coalesce(v_in.sort_order, 0), coalesce(v_in.is_active, true), p_user_id, p_user_id)
        RETURNING id INTO v_id;
    ELSE
        UPDATE latam_v3.app_workflow_states
           SET status_code = v_code, kind = v_in.kind, is_initial = coalesce(v_in.is_initial, false),
               is_closed = coalesce(v_in.is_closed, false), default_owner_team_id = v_in.default_owner_team_id,
               color = v_in.color, sort_order = coalesce(v_in.sort_order, 0), is_active = coalesce(v_in.is_active, true),
               updated_by = p_user_id, updated_at = now()
         WHERE id = v_id;
    END IF;

    SELECT * INTO v_res FROM latam_v3.usp_workflow_state_list(v_app.code, NULL, true) r WHERE r.id = v_id;
    RETURN v_res;
END;
$$;
