-- =====================================================================
-- latam_v3.usp_invoice_transition - the status engine: moves an invoice if the configuration allows it
-- Request:  p_app (application code or module slug), p_invoice_id, p_transition_id (from
--           usp_workflow_options_get) or p_to_status (status code, used when p_transition_id is NULL),
--           p_user_id (actor), p_payload jsonb (comment, guard values such as coding_complete /
--           skip_approval / numero_documento, assignees: {"assignees": {"CODING_USER": "<user uuid>"}}),
--           p_expected_version (row_version the caller read)
-- Checks:   version (CA409), the move is among the user's options (role precedence, from status, process,
--           path, country, owning team), guards, required assignee. Then applies status, GP stage, owning
--           team, assignee changes, flags, row_version + 1, updated_by / updated_at, and writes
--           latam_v3.app_invoice_status_history. Choosing the current status changes nothing (history only with a comment).
-- Response: latam_v3.udt_invoice_transition_result
-- Errors:   CA400 not allowed / ambiguous / guard or assignee missing / no version given /
--                 invoice in a closed status (workflow_states.is_closed; closed is final, H-OR-DB-002, except a
--                 rule with reopens_closed, H-OR-DB-003)
--           CA404 application, invoice or assignee user not found
--           CA409 invoice changed by someone else (stale p_expected_version)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_invoice_transition(
    p_app               text,
    p_invoice_id        uuid,
    p_transition_id     uuid,
    p_to_status         text,
    p_user_id           uuid,
    p_payload           jsonb DEFAULT '{}'::jsonb,
    p_expected_version  integer DEFAULT NULL
)
RETURNS latam_v3.udt_invoice_transition_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app           latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_table         text;
    v_invoice       jsonb;
    v_payload       jsonb := coalesce(p_payload, '{}'::jsonb);
    v_opt           latam_v3.udt_workflow_option_result;
    v_count         integer;
    t               latam_v3.app_workflow_transitions;
    v_to_status     varchar(60);
    v_to_stage      varchar(60);
    v_guard         text;
    v_role          latam_v3.app_workflow_roles;
    v_assignee      uuid;
    v_flag          record;
    v_comment       text := nullif(btrim(coalesce(p_payload ->> 'comment', '')), '');
    v_history_id    uuid;
    v_has_stage     boolean;
BEGIN
    IF p_user_id IS NULL OR NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE id = p_user_id AND status = 'Active') THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;
    IF p_expected_version IS NULL THEN
        RAISE EXCEPTION 'The invoice version is required.' USING ERRCODE = 'CA400';
    END IF;
    PERFORM set_config('app.user_id', p_user_id::text, true);
    v_table   := v_app.db_schema || '_invoices';
    v_invoice := latam_v3.ufn_workflow_invoice_get(v_app, p_invoice_id, true);
    v_has_stage := v_invoice ? 'stage';

    IF (v_invoice ->> 'row_version')::integer <> p_expected_version THEN
        RAISE EXCEPTION 'This invoice was changed by someone else. Reload it and try again.' USING ERRCODE = 'CA409';
    END IF;

    -- Closed is final (H-OR-DB-002): only "keep the current status" (comment) is possible, or a rule the user holds that
    -- carries reopens_closed (H-OR-DB-003; ufn_workflow_options offers only those on a closed invoice)
    IF EXISTS (SELECT 1 FROM latam_v3.app_workflow_states s
               WHERE s.application_id = v_app.id AND s.kind = 'STATUS' AND s.status_code = v_invoice ->> 'status' AND s.is_closed)
       AND NOT (p_transition_id IS NULL AND lower(btrim(coalesce(p_to_status, ''))) = lower(v_invoice ->> 'status'))
       AND NOT EXISTS (SELECT 1 FROM latam_v3.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o
                       WHERE (p_transition_id IS NOT NULL AND o.transition_id = p_transition_id)
                          OR (p_transition_id IS NULL AND lower(o.to_status) = lower(btrim(coalesce(p_to_status, ''))))) THEN
        RAISE EXCEPTION 'This invoice is closed (%): its status can no longer change.', v_invoice ->> 'status' USING ERRCODE = 'CA400';
    END IF;

    -- Pick the option
    IF p_transition_id IS NOT NULL THEN
        SELECT * INTO v_opt FROM latam_v3.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o WHERE o.transition_id = p_transition_id;
        IF v_opt.transition_id IS NULL THEN
            RAISE EXCEPTION 'This status change is not allowed for you on this invoice.' USING ERRCODE = 'CA400';
        END IF;
    ELSE
        IF nullif(btrim(p_to_status), '') IS NULL THEN
            RAISE EXCEPTION 'Choose the new status.' USING ERRCODE = 'CA400';
        END IF;
        SELECT count(*) INTO v_count FROM latam_v3.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o WHERE lower(o.to_status) = lower(btrim(p_to_status));
        IF v_count > 1 THEN
            RAISE EXCEPTION 'More than one action leads to status %; choose the action.', p_to_status USING ERRCODE = 'CA400';
        ELSIF v_count = 1 THEN
            SELECT * INTO v_opt FROM latam_v3.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o WHERE lower(o.to_status) = lower(btrim(p_to_status));
        ELSIF lower(btrim(p_to_status)) = lower(v_invoice ->> 'status') THEN
            -- Current status kept: nothing changes; record the comment if one was given
            IF v_comment IS NOT NULL THEN
                INSERT INTO latam_v3.app_invoice_status_history (application_id, invoice_id, invoice_code, from_status, to_status, from_stage, to_stage,
                                                        from_team_id, to_team_id, action_kind, actor_user_id, comment, payload)
                VALUES (v_app.id, p_invoice_id, v_invoice ->> 'invoice_code', v_invoice ->> 'status', v_invoice ->> 'status',
                        v_invoice ->> 'stage', v_invoice ->> 'stage', (v_invoice ->> 'team_id')::uuid, (v_invoice ->> 'team_id')::uuid,
                        'STATUS_CHANGE', p_user_id, v_comment, v_payload)
                RETURNING id INTO v_history_id;
            END IF;
            RETURN ROW(p_invoice_id, v_invoice ->> 'invoice_code', v_invoice ->> 'status', v_invoice ->> 'stage',
                       (v_invoice ->> 'team_id')::uuid, (v_invoice ->> 'assigned_user_id')::uuid,
                       (v_invoice ->> 'row_version')::integer, v_history_id)::latam_v3.udt_invoice_transition_result;
        ELSE
            RAISE EXCEPTION 'Status % is not allowed for you on this invoice.', p_to_status USING ERRCODE = 'CA400';
        END IF;
    END IF;

    SELECT * INTO t FROM latam_v3.app_workflow_transitions WHERE id = v_opt.transition_id;
    v_to_status := v_opt.to_status;
    v_to_stage  := v_opt.to_stage;

    -- Guards
    FOREACH v_guard IN ARRAY t.guard_codes LOOP
        IF NOT latam_v3.ufn_workflow_guard_check(v_guard, v_invoice, v_payload) THEN
            RAISE EXCEPTION 'Required before this change: %.', coalesce((SELECT name FROM latam_v3.app_workflow_guards WHERE code = v_guard), v_guard)
                USING ERRCODE = 'CA400';
        END IF;
    END LOOP;

    -- Required assignee: from the payload ("assignees": {"<ROLE_CODE>": "<user id>"}) or already on the invoice
    IF t.requires_assignee_role_id IS NOT NULL THEN
        SELECT * INTO v_role FROM latam_v3.app_workflow_roles WHERE id = t.requires_assignee_role_id;
        v_assignee := nullif(v_payload -> 'assignees' ->> v_role.code, '')::uuid;
        IF v_assignee IS NOT NULL THEN
            IF NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE id = v_assignee AND status = 'Active') THEN
                RAISE EXCEPTION 'The selected % was not found.', v_role.name USING ERRCODE = 'CA404';
            END IF;
            IF v_role.assignee_source = 'ASSIGNED_USER' THEN
                EXECUTE format('UPDATE latam_v3.%I SET assigned_user_id = $1 WHERE id = $2', v_table) USING v_assignee, p_invoice_id;
            ELSE
                INSERT INTO latam_v3.app_invoice_assignees (application_id, invoice_id, role_id, user_id, created_by, updated_by)
                VALUES (v_app.id, p_invoice_id, v_role.id, v_assignee, p_user_id, p_user_id)
                ON CONFLICT (application_id, invoice_id, role_id)
                DO UPDATE SET user_id = EXCLUDED.user_id, updated_by = EXCLUDED.updated_by, updated_at = now();
            END IF;
        ELSIF NOT (   (v_role.assignee_source = 'ASSIGNED_USER' AND v_invoice ->> 'assigned_user_id' IS NOT NULL)
                   OR EXISTS (SELECT 1 FROM latam_v3.app_invoice_assignees ia WHERE ia.application_id = v_app.id
                              AND ia.invoice_id = p_invoice_id AND ia.role_id = v_role.id)) THEN
            RAISE EXCEPTION 'Select the % first.', v_role.name USING ERRCODE = 'CA400';
        END IF;
    END IF;

    -- Clear assignees
    IF cardinality(t.clears_assignee_role_ids) > 0 THEN
        DELETE FROM latam_v3.app_invoice_assignees
        WHERE application_id = v_app.id AND invoice_id = p_invoice_id AND role_id = ANY (t.clears_assignee_role_ids);
        IF EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE id = ANY (t.clears_assignee_role_ids) AND assignee_source = 'ASSIGNED_USER') THEN
            EXECUTE format('UPDATE latam_v3.%I SET assigned_user_id = NULL WHERE id = $1', v_table) USING p_invoice_id;
        END IF;
    END IF;

    -- Flags: boolean invoice columns only
    FOR v_flag IN SELECT key, value FROM jsonb_each(t.set_flags) LOOP
        IF jsonb_typeof(v_invoice -> v_flag.key) = 'boolean' AND jsonb_typeof(v_flag.value) = 'boolean' THEN
            EXECUTE format('UPDATE latam_v3.%I SET %I = $1 WHERE id = $2', v_table, v_flag.key)
                USING (v_flag.value #>> '{}')::boolean, p_invoice_id;
        END IF;
    END LOOP;

    -- Status, stage, owning team, version
    IF v_has_stage THEN
        EXECUTE format('UPDATE latam_v3.%I SET status = $1, team_id = coalesce($2, team_id), row_version = row_version + 1,
                               updated_by = $3, updated_at = now(), stage = coalesce($5, stage) WHERE id = $4',
                       v_table)
            USING v_to_status, t.next_owner_team_id, p_user_id, p_invoice_id, v_to_stage;
    ELSE
        EXECUTE format('UPDATE latam_v3.%I SET status = $1, team_id = coalesce($2, team_id), row_version = row_version + 1,
                               updated_by = $3, updated_at = now() WHERE id = $4',
                       v_table)
            USING v_to_status, t.next_owner_team_id, p_user_id, p_invoice_id;
    END IF;

    INSERT INTO latam_v3.app_invoice_status_history (application_id, invoice_id, invoice_code, from_status, to_status, from_stage, to_stage,
                                            from_team_id, to_team_id, transition_id, action_kind, acting_role, actor_user_id, comment, payload)
    VALUES (v_app.id, p_invoice_id, v_invoice ->> 'invoice_code', v_invoice ->> 'status', v_to_status,
            v_invoice ->> 'stage', CASE WHEN v_has_stage THEN coalesce(v_to_stage, v_invoice ->> 'stage') END,
            (v_invoice ->> 'team_id')::uuid, coalesce(t.next_owner_team_id, (v_invoice ->> 'team_id')::uuid),
            t.id, t.action_kind, v_opt.acting_role_code, p_user_id, v_comment, v_payload)
    RETURNING id INTO v_history_id;

    v_invoice := latam_v3.ufn_workflow_invoice_get(v_app, p_invoice_id);
    RETURN ROW(p_invoice_id, v_invoice ->> 'invoice_code', v_invoice ->> 'status', v_invoice ->> 'stage',
               (v_invoice ->> 'team_id')::uuid, (v_invoice ->> 'assigned_user_id')::uuid,
               (v_invoice ->> 'row_version')::integer, v_history_id)::latam_v3.udt_invoice_transition_result;
END;
$$;
