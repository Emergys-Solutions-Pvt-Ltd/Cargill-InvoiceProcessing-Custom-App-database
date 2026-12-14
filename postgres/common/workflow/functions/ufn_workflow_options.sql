-- =====================================================================
-- latam_v3.ufn_workflow_options - the transitions p_user_id may make on an invoice (without the current-status option)
-- The user's roles are tried by precedence (latam_v3.ufn_workflow_user_roles); the first role with at least one
-- matching row gives the options. A SUPER_USER role with inherits_owner_team_rules and no rows of its own
-- uses the rows of the TEAM role of the invoice's owning team (GP: acts as the owning team).
-- A row matches when every condition is NULL or equal: from status, process, path (flow_turn_down),
-- country, owner team, and its invoice-only guards pass. Rows with a from status beat rows without one (fallback lists). SYSTEM rows are never offered.
-- An invoice in a closed status (workflow_states.is_closed) gets only rules with reopens_closed: closed is final (H-OR-DB-002)
-- with that one data-driven exception (H-OR-DB-003, ROSPBU Super User reopen).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_options(p_application_id uuid, p_invoice jsonb, p_user_id uuid)
RETURNS SETOF latam_v3.udt_workflow_option_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    r               latam_v3.app_workflow_roles;
    v_rule_roles    uuid[];
    v_from_state    uuid;
    v_process       uuid := (p_invoice ->> 'process_id')::uuid;
    v_path          text := CASE WHEN coalesce((p_invoice ->> 'flow_turn_down')::boolean, false) THEN 'TURN_DOWN' ELSE 'NORMAL' END;
    v_country       uuid := (p_invoice ->> 'country_id')::uuid;
    v_team          uuid := (p_invoice ->> 'team_id')::uuid;
    v_pass          integer;
    v_closed        boolean;
BEGIN
    SELECT s.id INTO v_from_state FROM latam_v3.app_workflow_states s
    WHERE s.application_id = p_application_id AND s.kind = 'STATUS' AND s.status_code = p_invoice ->> 'status' AND s.is_active;
    v_closed := EXISTS (SELECT 1 FROM latam_v3.app_workflow_states s
                        WHERE s.application_id = p_application_id AND s.kind = 'STATUS' AND s.status_code = p_invoice ->> 'status' AND s.is_closed);

    FOR r IN SELECT * FROM latam_v3.ufn_workflow_user_roles(p_application_id, p_invoice, p_user_id) LOOP
        FOR v_pass IN 1..2 LOOP
            IF v_pass = 1 THEN
                v_rule_roles := ARRAY[r.id];
            ELSIF r.role_kind = 'SUPER_USER' AND r.inherits_owner_team_rules AND v_team IS NOT NULL THEN
                v_rule_roles := ARRAY(SELECT o.id FROM latam_v3.app_workflow_roles o
                                      WHERE o.application_id = p_application_id AND o.role_kind = 'TEAM'
                                        AND o.team_id = v_team AND o.is_active);
            ELSE
                EXIT;
            END IF;

            RETURN QUERY
            WITH m AS (
                SELECT t.*, bool_or(t.from_state_id IS NOT NULL) OVER () AS any_specific
                FROM latam_v3.app_workflow_transitions t
                JOIN latam_v3.app_workflow_states ts ON ts.id = t.to_state_id AND ts.is_active
                WHERE t.application_id = p_application_id
                  AND t.is_active
                  AND t.action_kind <> 'SYSTEM'
                  AND (NOT v_closed OR t.reopens_closed)
                  AND t.actor_role_id = ANY (v_rule_roles)
                  AND (t.from_state_id IS NULL OR t.from_state_id = v_from_state)
                  AND (t.process_id    IS NULL OR t.process_id    = v_process)
                  AND (t.path          IS NULL OR t.path          = v_path)
                  AND (t.country_id    IS NULL OR t.country_id    = v_country)
                  AND (t.owner_team_id IS NULL OR t.owner_team_id = v_team)
                  -- guards decided by the invoice alone (no payload key) must already pass
                  AND NOT EXISTS (SELECT 1 FROM unnest(t.guard_codes) gc
                                  JOIN latam_v3.app_workflow_guards g ON g.code = gc AND g.payload_key IS NULL
                                  WHERE NOT latam_v3.ufn_workflow_guard_check(gc, p_invoice, '{}'::jsonb))
            )
            SELECT m.id, m.action_kind, r.code, ts.status_code, st.name, sg.status_code,
                   m.next_owner_team_id, nt.name, m.guard_codes, ar.code, false, m.sort_order
            FROM m
            JOIN latam_v3.app_workflow_states ts ON ts.id = m.to_state_id
            JOIN latam_v3.app_statuses st ON st.code = ts.status_code
            LEFT JOIN latam_v3.app_workflow_states sg ON sg.id = m.to_stage_id
            LEFT JOIN latam_v3.app_teams nt ON nt.id = m.next_owner_team_id
            LEFT JOIN latam_v3.app_workflow_roles ar ON ar.id = m.requires_assignee_role_id
            WHERE m.from_state_id IS NOT NULL OR NOT m.any_specific
            ORDER BY m.sort_order, ts.sort_order, m.action_kind;

            IF FOUND THEN
                RETURN;
            END IF;
        END LOOP;
    END LOOP;
END;
$$;
