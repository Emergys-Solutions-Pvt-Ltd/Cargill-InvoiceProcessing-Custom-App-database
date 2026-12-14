-- =====================================================================
-- latam_v3.usp_workflow_transition_save - create or update a transition rule
-- Request:  p_app, p_transition jsonb (latam_v3.udt_workflow_transition_input; id NULL = create; keys left out keep
--           their value on update), p_user_id
-- Checks:   actor role, from / to status (kind STATUS), to stage (kind STAGE), required / cleared assignee
--           roles (kind ASSIGNEE) belong to the application; process, country and teams exist; guard codes
--           are active latam_v3.app_workflow_guards; set_flags is an object of booleans; path NORMAL / TURN_DOWN.
-- Response: latam_v3.udt_workflow_transition_result
-- Errors:   CA400 invalid reference / value, or an active rule out of a closed status (closed is final, H-OR-DB-002)
--           unless it carries reopens_closed (H-OR-DB-003); reopens_closed on a rule whose from-status is not closed,
--           CA404 application / transition not found,
--           CA409 the same rule already exists
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_transition_save(p_app text, p_transition jsonb, p_user_id uuid)
RETURNS latam_v3.udt_workflow_transition_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_base  latam_v3.udt_workflow_transition_input;
    v_in    latam_v3.udt_workflow_transition_input;
    v_id    uuid := nullif(p_transition ->> 'id', '')::uuid;
    v_bad   text;
    v_res   latam_v3.udt_workflow_transition_result;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, actor_role_id, from_state_id, process_id, path, country_id, owner_team_id, action_kind, to_state_id,
               to_stage_id, guard_codes, next_owner_team_id, requires_assignee_role_id, clears_assignee_role_ids, set_flags,
               sort_order, source_ref, notes, is_active, reopens_closed
          INTO v_base
        FROM latam_v3.app_workflow_transitions WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Transition not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_transition, '{}'::jsonb));
    v_in.action_kind := upper(coalesce(v_in.action_kind, 'STATUS_CHANGE'));
    v_in.path := upper(nullif(btrim(v_in.path), ''));
    v_in.guard_codes := coalesce(v_in.guard_codes, '{}');
    v_in.clears_assignee_role_ids := coalesce(v_in.clears_assignee_role_ids, '{}');
    v_in.set_flags := coalesce(v_in.set_flags, '{}'::jsonb);
    v_in.reopens_closed := coalesce(v_in.reopens_closed, false);

    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE id = v_in.actor_role_id AND application_id = v_app.id) THEN
        RAISE EXCEPTION 'Choose the role that makes this change.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.to_state_id AND application_id = v_app.id AND kind = 'STATUS') THEN
        RAISE EXCEPTION 'Choose the new status.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.from_state_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.from_state_id AND application_id = v_app.id AND kind = 'STATUS') THEN
        RAISE EXCEPTION 'Unknown current status.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(v_in.is_active, true) AND NOT v_in.reopens_closed
       AND EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.from_state_id AND is_closed) THEN
        RAISE EXCEPTION 'A closed status is final: no change can start from it.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.reopens_closed AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.from_state_id AND is_closed) THEN
        RAISE EXCEPTION 'Reopen applies only to a rule that starts from a closed status.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.to_stage_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.to_stage_id AND application_id = v_app.id AND kind = 'STAGE') THEN
        RAISE EXCEPTION 'Unknown stage.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.action_kind NOT IN ('STATUS_CHANGE', 'APPROVE', 'REJECT', 'RETURN', 'PREVIOUS_TEAM', 'SYSTEM') THEN
        RAISE EXCEPTION 'Action must be STATUS_CHANGE, APPROVE, REJECT, RETURN, PREVIOUS_TEAM or SYSTEM.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.path IS NOT NULL AND v_in.path NOT IN ('NORMAL', 'TURN_DOWN') THEN
        RAISE EXCEPTION 'Path must be NORMAL or TURN_DOWN (or empty for any).' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.process_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_processes WHERE id = v_in.process_id) THEN
        RAISE EXCEPTION 'Unknown process.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.country_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_countries WHERE id = v_in.country_id) THEN
        RAISE EXCEPTION 'Unknown country.' USING ERRCODE = 'CA400';
    END IF;
    IF (v_in.owner_team_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = v_in.owner_team_id))
       OR (v_in.next_owner_team_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = v_in.next_owner_team_id)) THEN
        RAISE EXCEPTION 'Unknown team.' USING ERRCODE = 'CA400';
    END IF;
    SELECT string_agg(g, ', ') INTO v_bad FROM unnest(v_in.guard_codes) g
    WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_guards wg WHERE wg.code = g AND wg.is_active);
    IF v_bad IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown guard: %.', v_bad USING ERRCODE = 'CA400';
    END IF;
    IF EXISTS (SELECT 1 FROM unnest(array_append(v_in.clears_assignee_role_ids, v_in.requires_assignee_role_id)) x
               WHERE x IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles r
                                                   WHERE r.id = x AND r.application_id = v_app.id AND r.role_kind = 'ASSIGNEE')) THEN
        RAISE EXCEPTION 'Assignee roles must be ASSIGNEE roles of this application.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_in.set_flags) <> 'object'
       OR EXISTS (SELECT 1 FROM jsonb_each(v_in.set_flags) e WHERE jsonb_typeof(e.value) <> 'boolean') THEN
        RAISE EXCEPTION 'Flags must be an object of true / false values.' USING ERRCODE = 'CA400';
    END IF;

    BEGIN
        IF v_id IS NULL THEN
            INSERT INTO latam_v3.app_workflow_transitions (application_id, actor_role_id, from_state_id, process_id, path, country_id,
                owner_team_id, action_kind, to_state_id, to_stage_id, guard_codes, next_owner_team_id, requires_assignee_role_id,
                clears_assignee_role_ids, set_flags, sort_order, source_ref, notes, is_active, reopens_closed, created_by, updated_by)
            VALUES (v_app.id, v_in.actor_role_id, v_in.from_state_id, v_in.process_id, v_in.path, v_in.country_id,
                v_in.owner_team_id, v_in.action_kind, v_in.to_state_id, v_in.to_stage_id, v_in.guard_codes, v_in.next_owner_team_id,
                v_in.requires_assignee_role_id, v_in.clears_assignee_role_ids, v_in.set_flags, coalesce(v_in.sort_order, 0),
                v_in.source_ref, v_in.notes, coalesce(v_in.is_active, true), v_in.reopens_closed, p_user_id, p_user_id)
            RETURNING id INTO v_id;
        ELSE
            UPDATE latam_v3.app_workflow_transitions
               SET actor_role_id = v_in.actor_role_id, from_state_id = v_in.from_state_id, process_id = v_in.process_id,
                   path = v_in.path, country_id = v_in.country_id, owner_team_id = v_in.owner_team_id,
                   action_kind = v_in.action_kind, to_state_id = v_in.to_state_id, to_stage_id = v_in.to_stage_id,
                   guard_codes = v_in.guard_codes, next_owner_team_id = v_in.next_owner_team_id,
                   requires_assignee_role_id = v_in.requires_assignee_role_id,
                   clears_assignee_role_ids = v_in.clears_assignee_role_ids, set_flags = v_in.set_flags,
                   sort_order = coalesce(v_in.sort_order, 0), source_ref = v_in.source_ref, notes = v_in.notes,
                   is_active = coalesce(v_in.is_active, true), reopens_closed = v_in.reopens_closed,
                   updated_by = p_user_id, updated_at = now()
             WHERE id = v_id;
        END IF;
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'The same transition already exists.' USING ERRCODE = 'CA409';
    END;

    SELECT id, actor_role_id, actor_role_code, from_state_id, from_status, process_id, process_name, path, country_id,
           owner_team_id, owner_team_name, action_kind, to_state_id, to_status, to_stage_id, to_stage, guard_codes,
           next_owner_team_id, next_owner_team_name, requires_assignee_role_id, clears_assignee_role_ids, set_flags,
           sort_order, source_ref, notes, is_active, reopens_closed
      INTO v_res
    FROM latam_v3.vw_workflow_transitions WHERE id = v_id;
    RETURN v_res;
END;
$$;
