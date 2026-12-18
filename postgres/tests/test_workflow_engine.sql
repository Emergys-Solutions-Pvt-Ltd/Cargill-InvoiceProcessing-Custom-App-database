-- =====================================================================
-- Database tests for the phase 1 workflow configuration and status engine (common/workflow).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f database/postgres/tests/test_workflow_engine.sql
-- Each block uses ASSERT; the first failure aborts the script with a message.
-- Creates its own test application (code ZZWF, invoices in the rospbu schema), teams, users and statuses,
-- so it does not need seed/seed.sql. Covers:
--   1 config save + validation + audit / access_version, 2 options (owner team, current status),
--   3 allowed move + history, 4 stale version, 5 disallowed move, 6 wrong team, 7 missing guard,
--   8 required assignee, 9 role precedence (assignee first), 10 Super User acts as owning team,
--   11 field access lookup, 12 current status kept, 13 deactivated transition, 14 reference data loaded
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

CREATE TEMP TABLE t_ctx (k text PRIMARY KEY, v uuid) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.ctx(p_k text) RETURNS uuid LANGUAGE sql AS $$ SELECT v FROM t_ctx WHERE k = p_k $$;

-- ---- Setup: application, module, statuses, teams, users, memberships ----
DO $$
DECLARE
    v_app uuid; v_mod uuid; v_ta uuid; v_tb uuid; v_ts uuid;
    v_ua uuid; v_ub uuid; v_uc uuid; v_us uuid;
BEGIN
    INSERT INTO latam_v3.app_applications (code, name, description, db_schema) VALUES ('ZZWF', 'ZZ Workflow Test', 'test only', 'rospbu')
    RETURNING id INTO v_app;
    INSERT INTO latam_v3.app_modules (application_id, slug, name, invoice_prefix) VALUES (v_app, 'zz-wf', 'ZZ Workflow', 'ZZWF')
    RETURNING id INTO v_mod;
    INSERT INTO latam_v3.app_statuses (code, name, sort_order) VALUES
        ('ZZ Start', 'ZZ Start', 901), ('ZZ Next', 'ZZ Next', 902), ('ZZ Done', 'ZZ Done', 903);
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ WF Team A') RETURNING id INTO v_ta;
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ WF Team B') RETURNING id INTO v_tb;
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ WF Super') RETURNING id INTO v_ts;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-a', 'zzwf-a@example.com', 'ZZ WF A') RETURNING id INTO v_ua;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-b', 'zzwf-b@example.com', 'ZZ WF B') RETURNING id INTO v_ub;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-c', 'zzwf-c@example.com', 'ZZ WF C') RETURNING id INTO v_uc;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-s', 'zzwf-s@example.com', 'ZZ WF S') RETURNING id INTO v_us;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES
        (v_mod, v_ta, v_ua, 'ZZ WF A', 'zzwf-a@example.com', 'zzwfa'),
        (v_mod, v_tb, v_ub, 'ZZ WF B', 'zzwf-b@example.com', 'zzwfb'),
        (v_mod, v_ta, NULL, 'ZZ WF C', 'zzwf-c@example.com', 'zzwfc'),     -- matched by e-mail
        (v_mod, v_ts, v_us, 'ZZ WF S', 'zzwf-s@example.com', 'zzwfs');
    INSERT INTO t_ctx VALUES ('app', v_app), ('mod', v_mod), ('ta', v_ta), ('tb', v_tb), ('ts', v_ts),
                             ('ua', v_ua), ('ub', v_ub), ('uc', v_uc), ('us', v_us);
END $$;

-- ---- 1. Configuration through the save functions ----
DO $$
DECLARE
    v_ver0  bigint;
    v_role  latam_v3.udt_workflow_role_result;
    v_st    latam_v3.udt_workflow_state_result;
    v_tr    latam_v3.udt_workflow_transition_result;
    v_team  latam_v3.udt_application_team_result;
BEGIN
    PERFORM set_config('app.user_id', '', true);
    v_team := latam_v3.usp_application_team_save('ZZWF', jsonb_build_object('team_id', pg_temp.ctx('ta'), 'team_type', 'WORK'), pg_temp.ctx('ua'));
    ASSERT v_team.team_name = 'ZZ WF Team A', 'team linked';
    BEGIN
        PERFORM latam_v3.usp_application_team_save('ZZWF', jsonb_build_object('team_id', pg_temp.ctx('ta')), pg_temp.ctx('ua'));
        RAISE EXCEPTION 'expected CA409 for a team linked twice';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    v_ver0 := (latam_v3.usp_workflow_settings_get('zz-wf')).access_version;     -- resolved by module slug too

    v_role := latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'team_a', 'name', 'Team A', 'role_kind', 'TEAM', 'team_id', pg_temp.ctx('ta'), 'precedence', 50), pg_temp.ctx('ua'));
    ASSERT v_role.code = 'TEAM_A' AND v_role.team_name = 'ZZ WF Team A', 'role saved, code upper-cased';
    INSERT INTO t_ctx VALUES ('r_a', v_role.id);
    INSERT INTO t_ctx VALUES ('r_b', (latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'TEAM_B', 'name', 'Team B', 'role_kind', 'TEAM', 'team_id', pg_temp.ctx('tb'), 'precedence', 50), NULL)).id);
    INSERT INTO t_ctx VALUES ('r_c', (latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'CODER', 'name', 'Coder', 'role_kind', 'ASSIGNEE', 'assignee_source', 'INVOICE_ASSIGNEE', 'precedence', 10), NULL)).id);
    INSERT INTO t_ctx VALUES ('r_s', (latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'SUPER', 'name', 'Super', 'role_kind', 'SUPER_USER', 'team_id', pg_temp.ctx('ts'), 'precedence', 90, 'inherits_owner_team_rules', true), NULL)).id);
    BEGIN
        PERFORM latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'Team_A', 'name', 'Dup', 'role_kind', 'ANY_USER'), NULL);
        RAISE EXCEPTION 'expected CA409 for a duplicate role code';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('code', 'X', 'name', 'X', 'role_kind', 'TEAM'), NULL);
        RAISE EXCEPTION 'expected CA400 for a TEAM role without team';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    -- partial update keeps the other values
    v_role := latam_v3.usp_workflow_role_save('ZZWF', jsonb_build_object('id', pg_temp.ctx('r_a'), 'name', 'Team A renamed'), NULL);
    ASSERT v_role.name = 'Team A renamed' AND v_role.team_id = pg_temp.ctx('ta') AND v_role.precedence = 50, 'partial role update';

    v_st := latam_v3.usp_workflow_state_save('ZZWF', '{"status_code": "zz start", "is_initial": true}', NULL);
    ASSERT v_st.status_code = 'ZZ Start' AND v_st.kind = 'STATUS', 'state saved with the vocabulary code';
    INSERT INTO t_ctx VALUES ('s_start', v_st.id);
    INSERT INTO t_ctx VALUES ('s_next', (latam_v3.usp_workflow_state_save('ZZWF', '{"status_code": "ZZ Next"}', NULL)).id);
    INSERT INTO t_ctx VALUES ('s_done', (latam_v3.usp_workflow_state_save('ZZWF', '{"status_code": "ZZ Done", "is_closed": true}', NULL)).id);
    BEGIN
        PERFORM latam_v3.usp_workflow_state_save('ZZWF', '{"status_code": "ZZ Unknown"}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_state_save('ZZWF', '{"status_code": "ZZ Next"}', NULL);
        RAISE EXCEPTION 'expected CA409 for a status enabled twice';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;

    -- Team A: Start -> Next (to team B, comment required), Start -> Done (document number required)
    v_tr := latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
        'actor_role_id', pg_temp.ctx('r_a'), 'from_state_id', pg_temp.ctx('s_start'), 'owner_team_id', pg_temp.ctx('ta'),
        'to_state_id', pg_temp.ctx('s_next'), 'next_owner_team_id', pg_temp.ctx('tb'), 'guard_codes', '{COMMENT}', 'source_ref', 'test'), pg_temp.ctx('ua'));
    ASSERT v_tr.from_status = 'ZZ Start' AND v_tr.to_status = 'ZZ Next' AND v_tr.next_owner_team_name = 'ZZ WF Team B', 'transition saved';
    INSERT INTO t_ctx VALUES ('t_a_next', v_tr.id);
    INSERT INTO t_ctx VALUES ('t_a_done', (latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
        'actor_role_id', pg_temp.ctx('r_a'), 'from_state_id', pg_temp.ctx('s_start'), 'owner_team_id', pg_temp.ctx('ta'),
        'to_state_id', pg_temp.ctx('s_done'), 'guard_codes', '{DOCUMENT_NUMBER}', 'sort_order', 20), NULL)).id);
    -- Team B: Next -> Done; Next -> Start (back to team A, needs a Coder)
    INSERT INTO t_ctx VALUES ('t_b_done', (latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
        'actor_role_id', pg_temp.ctx('r_b'), 'from_state_id', pg_temp.ctx('s_next'), 'owner_team_id', pg_temp.ctx('tb'),
        'to_state_id', pg_temp.ctx('s_done')), NULL)).id);
    INSERT INTO t_ctx VALUES ('t_b_start', (latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
        'actor_role_id', pg_temp.ctx('r_b'), 'from_state_id', pg_temp.ctx('s_next'), 'owner_team_id', pg_temp.ctx('tb'),
        'action_kind', 'RETURN', 'to_state_id', pg_temp.ctx('s_start'), 'next_owner_team_id', pg_temp.ctx('ta'),
        'requires_assignee_role_id', pg_temp.ctx('r_c')), NULL)).id);
    -- Coder: Start -> Next, any owner
    INSERT INTO t_ctx VALUES ('t_c_next', (latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
        'actor_role_id', pg_temp.ctx('r_c'), 'from_state_id', pg_temp.ctx('s_start'), 'to_state_id', pg_temp.ctx('s_next')), NULL)).id);

    BEGIN
        PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_a'),
            'to_state_id', pg_temp.ctx('s_next'), 'guard_codes', '{NO_SUCH_GUARD}'), NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown guard';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_a'),
            'to_state_id', pg_temp.ctx('s_next'), 'set_flags', '{"x": 1}'), NULL);
        RAISE EXCEPTION 'expected CA400 for a non-boolean flag';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object(
            'actor_role_id', pg_temp.ctx('r_b'), 'from_state_id', pg_temp.ctx('s_next'), 'owner_team_id', pg_temp.ctx('tb'),
            'to_state_id', pg_temp.ctx('s_done')), NULL);
        RAISE EXCEPTION 'expected CA409 for a duplicate transition';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;

    ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_transition_list('ZZWF', '{}', 1, 2)) = 2, 'transition list page size';
    ASSERT (SELECT total_items FROM latam_v3.usp_workflow_transition_list('ZZWF', '{}', 1, 2) LIMIT 1) = 5, 'transition list total';
    ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_transition_list('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b')))) = 2, 'filter by role';

    ASSERT (latam_v3.usp_workflow_settings_get('ZZWF')).access_version > v_ver0, 'access_version bumped by config changes';
    ASSERT EXISTS (SELECT 1 FROM latam_v3.app_workflow_config_audit WHERE application_id = pg_temp.ctx('app')
                   AND table_name = 'app_workflow_transitions' AND action = 'I' AND actor_user_id = pg_temp.ctx('ua')), 'audit row with actor';
    ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_config_audit_list('ZZWF', 1, 3)) = 3, 'audit list paged';
END $$;

-- ---- Invoices: inv1 (Start, team A), inv2 (Start, team B), inv3 (Start, team A, coder C) ----
DO $$
DECLARE v_id uuid;
BEGIN
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-1', pg_temp.ctx('mod'), 10, current_date, 'ZZ Start', pg_temp.ctx('ta')) RETURNING id INTO v_id;
    INSERT INTO t_ctx VALUES ('inv1', v_id);
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-2', pg_temp.ctx('mod'), 10, current_date, 'ZZ Start', pg_temp.ctx('tb')) RETURNING id INTO v_id;
    INSERT INTO t_ctx VALUES ('inv2', v_id);
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-3', pg_temp.ctx('mod'), 10, current_date, 'ZZ Start', pg_temp.ctx('ta')) RETURNING id INTO v_id;
    INSERT INTO t_ctx VALUES ('inv3', v_id);
    PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'coder', pg_temp.ctx('uc'), pg_temp.ctx('ua'));
END $$;

-- ---- 2. Options ----
DO $$
BEGIN
    ASSERT (SELECT string_agg(to_status || ':' || is_current, ',' ORDER BY sort_order, to_status)
            FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ua')))
           = 'ZZ Start:true,ZZ Next:false,ZZ Done:false', 'team A on its own invoice: Next, Done + current';
    ASSERT (SELECT string_agg(to_status, ',') FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ub'))) = 'ZZ Start',
           'team B on a Start invoice: current status only';
    ASSERT (SELECT acting_role_code FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ua')) WHERE to_status = 'ZZ Next') = 'TEAM_A',
           'acting role reported';
    BEGIN
        PERFORM latam_v3.usp_workflow_options_get('ZZWF', '00000000-0000-0000-0000-000000000000', pg_temp.ctx('ua'));
        RAISE EXCEPTION 'expected CA404 for an unknown invoice';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_options_get('NO-SUCH-APP', pg_temp.ctx('inv1'), pg_temp.ctx('ua'));
        RAISE EXCEPTION 'expected CA404 for an unknown application';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL;
    END;
END $$;

-- ---- 3. Allowed move, history written ----
DO $$
DECLARE v_res latam_v3.udt_invoice_transition_result;
BEGIN
    v_res := latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_a_next'), NULL, pg_temp.ctx('ua'),
                                        '{"comment": "to team B"}', 1);
    ASSERT v_res.status = 'ZZ Next' AND v_res.team_id = pg_temp.ctx('tb') AND v_res.row_version = 2, 'moved, team and version changed';
    ASSERT (SELECT updated_by FROM latam_v3.rospbu_invoices WHERE id = pg_temp.ctx('inv1')) = pg_temp.ctx('ua'), 'updated_by set';
    ASSERT (SELECT count(*) FROM latam_v3.usp_invoice_status_history_list('ZZWF', pg_temp.ctx('inv1'))) = 1, 'one history row';
    ASSERT (SELECT from_status || '>' || to_status || '|' || to_team_name || '|' || acting_role || '|' || comment || '|' || actor_name
            FROM latam_v3.usp_invoice_status_history_list('ZZWF', pg_temp.ctx('inv1')))
           = 'ZZ Start>ZZ Next|ZZ WF Team B|TEAM_A|to team B|ZZ WF A', 'history content';
END $$;

-- ---- 4. Stale version ----
DO $$
BEGIN
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_b_done'), NULL, pg_temp.ctx('ub'), '{}', 1);
        RAISE EXCEPTION 'expected CA409 for a stale version';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_b_done'), NULL, pg_temp.ctx('ub'), '{}', NULL);
        RAISE EXCEPTION 'expected CA400 without a version';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
END $$;

-- ---- 5. Disallowed move (team A on an invoice now in Next with team B) ----
DO $$
BEGIN
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_b_done'), NULL, pg_temp.ctx('ua'), '{}', 2);
        RAISE EXCEPTION 'expected CA400: another role''s transition';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), NULL, 'ZZ Done', pg_temp.ctx('ua'), '{}', 2);
        RAISE EXCEPTION 'expected CA400: status not among the options';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    ASSERT (SELECT row_version FROM latam_v3.rospbu_invoices WHERE id = pg_temp.ctx('inv1')) = 2, 'nothing changed';
END $$;

-- ---- 6. Wrong team: invoice in Start owned by team B, team A may not move it ----
DO $$
BEGIN
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv2'), pg_temp.ctx('t_a_next'), NULL, pg_temp.ctx('ua'), '{"comment": "x"}', 1);
        RAISE EXCEPTION 'expected CA400: invoice not owned by team A';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
END $$;

-- ---- 7. Missing guard ----
DO $$
DECLARE v_res latam_v3.udt_invoice_transition_result;
BEGIN
    UPDATE latam_v3.rospbu_invoices SET team_id = pg_temp.ctx('ta') WHERE id = pg_temp.ctx('inv2');
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv2'), pg_temp.ctx('t_a_done'), NULL, pg_temp.ctx('ua'), '{}', 1);
        RAISE EXCEPTION 'expected CA400: document number missing';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        ASSERT SQLERRM LIKE 'Required before this change: N° de documento%', 'guard named in the message';
    END;
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv2'), pg_temp.ctx('t_a_next'), NULL, pg_temp.ctx('ua'), '{"comment": "  "}', 1);
        RAISE EXCEPTION 'expected CA400: blank comment';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    v_res := latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv2'), NULL, 'zz done', pg_temp.ctx('ua'), '{"numero_documento": "123"}', 1);
    ASSERT v_res.status = 'ZZ Done', 'guard passes from the payload; status chosen by code';
END $$;

-- ---- 8. Required assignee (team B returns inv1 to Start: a Coder must be named) ----
DO $$
DECLARE v_res latam_v3.udt_invoice_transition_result;
BEGIN
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_b_start'), NULL, pg_temp.ctx('ub'), '{}', 2);
        RAISE EXCEPTION 'expected CA400: Coder missing';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    v_res := latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_b_start'), NULL, pg_temp.ctx('ub'),
                                        jsonb_build_object('assignees', jsonb_build_object('CODER', pg_temp.ctx('uc'))), 2);
    ASSERT v_res.status = 'ZZ Start' AND v_res.team_id = pg_temp.ctx('ta') AND v_res.row_version = 3, 'returned to team A';
    ASSERT EXISTS (SELECT 1 FROM latam_v3.app_invoice_assignees WHERE invoice_id = pg_temp.ctx('inv1') AND role_id = pg_temp.ctx('r_c')
                   AND user_id = pg_temp.ctx('uc')), 'assignee stored';
END $$;

-- ---- 9. Precedence: user C is in team A (by e-mail) and the Coder of inv3; the Coder role (10) wins ----
DO $$
BEGIN
    ASSERT (SELECT string_agg(acting_role_code || ':' || to_status, ',') FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('uc'))
            WHERE NOT is_current) = 'CODER:ZZ Next', 'assignee role first, team options not mixed in';
    DELETE FROM latam_v3.app_invoice_assignees WHERE invoice_id = pg_temp.ctx('inv3');
    ASSERT (SELECT string_agg(DISTINCT acting_role_code, ',') FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('uc'))
            WHERE NOT is_current) = 'TEAM_A', 'without the assignment: team role (member matched by e-mail)';
END $$;

-- ---- 10. Super User acts as the owning team ----
DO $$
BEGIN
    UPDATE latam_v3.rospbu_invoices SET status = 'ZZ Next', team_id = pg_temp.ctx('tb'), row_version = row_version + 1 WHERE id = pg_temp.ctx('inv3');
    ASSERT (SELECT string_agg(acting_role_code || ':' || to_status, ',' ORDER BY to_status) FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('us'))
            WHERE NOT is_current) = 'SUPER:ZZ Done,SUPER:ZZ Start', 'Super User gets the owning team''s options';
    ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('ua')) WHERE NOT is_current) = 0,
           'team A has nothing on a team B invoice';
END $$;

-- ---- 11. Field access ----
DO $$
BEGIN
    PERFORM latam_v3.usp_field_access_rule_save('ZZWF', '{"field_key": "amount", "access": "read_only"}', NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZWF', jsonb_build_object('field_key', 'amount', 'access', 'EDITABLE',
            'role_id', pg_temp.ctx('r_a'), 'state_id', pg_temp.ctx('s_start')), NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZWF', jsonb_build_object('field_key', 'amount', 'access', 'HIDDEN', 'role_id', pg_temp.ctx('r_b')), NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZWF', jsonb_build_object('screen', 'other', 'field_key', 'amount', 'access', 'HIDDEN'), NULL);
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZWF', '{"field_key": "amount", "access": "READ_ONLY"}', NULL);
        RAISE EXCEPTION 'expected CA409 for a duplicate field rule';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    -- inv1: status Start, team A
    ASSERT (SELECT access FROM latam_v3.usp_field_access_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ua')) WHERE field_key = 'amount') = 'EDITABLE', 'role + status rule';
    ASSERT (SELECT access FROM latam_v3.usp_field_access_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ub')) WHERE field_key = 'amount') = 'HIDDEN', 'role rule';
    ASSERT (SELECT access FROM latam_v3.usp_field_access_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('ua')) WHERE field_key = 'amount') = 'READ_ONLY',
           'status Next: team A falls back to the default rule';
    ASSERT (SELECT access FROM latam_v3.usp_field_access_get('ZZWF', pg_temp.ctx('inv3'), pg_temp.ctx('us')) WHERE field_key = 'amount') = 'HIDDEN',
           'Super User gets the owning team''s (B) rule';
    ASSERT (SELECT access FROM latam_v3.usp_field_access_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ua'), 'other') WHERE field_key = 'amount') = 'HIDDEN', 'per screen';
    ASSERT (SELECT total_items FROM latam_v3.usp_field_access_rule_list('ZZWF', '{}') LIMIT 1) = 4, 'field rule list';
END $$;

-- ---- 12. Current status kept: nothing changes; history only with a comment ----
DO $$
DECLARE v_res latam_v3.udt_invoice_transition_result; v_n integer;
BEGIN
    v_n := (SELECT count(*) FROM latam_v3.app_invoice_status_history WHERE invoice_id = pg_temp.ctx('inv1'));
    v_res := latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), NULL, 'ZZ Start', pg_temp.ctx('ub'), '{}', 3);
    ASSERT v_res.row_version = 3 AND v_res.history_id IS NULL, 'no change, no history';
    v_res := latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), NULL, 'ZZ Start', pg_temp.ctx('ua'), '{"comment": "note"}', 3);
    ASSERT v_res.row_version = 3 AND v_res.history_id IS NOT NULL, 'comment recorded';
    ASSERT (SELECT count(*) FROM latam_v3.app_invoice_status_history WHERE invoice_id = pg_temp.ctx('inv1')) = v_n + 1, 'one history row added';
END $$;

-- ---- 13. Deactivated transition is no longer offered or accepted ----
DO $$
BEGIN
    PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'transition', pg_temp.ctx('t_a_done'), false, pg_temp.ctx('ua'));
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.usp_workflow_options_get('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('ua')) WHERE to_status = 'ZZ Done'),
           'deactivated option hidden';
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', pg_temp.ctx('inv1'), pg_temp.ctx('t_a_done'), NULL, pg_temp.ctx('ua'), '{"numero_documento": "1"}', 3);
        RAISE EXCEPTION 'expected CA400 for a deactivated transition';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'nonsense', pg_temp.ctx('t_a_done'), false, NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown entity';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
END $$;

-- ---- 15. Phase 1 fixes (H-OR-DB-001) ----
-- 15a. usp_invoice_assignee_set checks the actor (B2 REQUEST 2)
DO $$
DECLARE v_id uuid; v_any uuid;
BEGIN
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-4', pg_temp.ctx('mod'), 10, current_date, 'ZZ Start', pg_temp.ctx('ta')) RETURNING id INTO v_id;
    BEGIN   -- team B: the invoice is not with it
        PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'CODER', pg_temp.ctx('uc'), pg_temp.ctx('ub'));
        RAISE EXCEPTION 'expected CA400: team B may not assign on a team A invoice';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN   -- no actor
        PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'CODER', pg_temp.ctx('uc'), NULL);
        RAISE EXCEPTION 'expected CA400 without an actor';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    -- a catch-all ANY_USER rule gives no assign right
    v_any := (latam_v3.usp_workflow_role_save('ZZWF', '{"code": "ANYONE", "name": "Any user", "role_kind": "ANY_USER", "precedence": 1}', NULL)).id;
    PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', v_any, 'from_state_id', pg_temp.ctx('s_start'),
        'to_state_id', pg_temp.ctx('s_next'), 'source_ref', 'test'), NULL);
    ASSERT EXISTS (SELECT 1 FROM latam_v3.usp_workflow_options_get('ZZWF', v_id, pg_temp.ctx('ub')) WHERE acting_role_code = 'ANYONE'),
           'team B now has an ANY_USER option';
    BEGIN
        PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'CODER', pg_temp.ctx('uc'), pg_temp.ctx('ub'));
        RAISE EXCEPTION 'expected CA400: an ANY_USER option is not enough to assign';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'role', v_any, false, NULL);
    -- team A holds the invoice: allowed
    PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'CODER', pg_temp.ctx('uc'), pg_temp.ctx('ua'));
    ASSERT EXISTS (SELECT 1 FROM latam_v3.app_invoice_assignees WHERE invoice_id = v_id AND user_id = pg_temp.ctx('uc')), 'holder assigned the coder';
    -- an Admin is allowed on any invoice
    UPDATE latam_v3.app_auth_users SET role = 'Admin' WHERE id = pg_temp.ctx('ub');
    PERFORM latam_v3.usp_invoice_assignee_set('ZZWF', v_id, 'CODER', NULL, pg_temp.ctx('ub'));
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_invoice_assignees WHERE invoice_id = v_id), 'admin cleared the coder';
    UPDATE latam_v3.app_auth_users SET role = 'User' WHERE id = pg_temp.ctx('ub');
END $$;

-- 15b. Create starts only in an initial state (B2 REQUEST 1); ZZWF's initial state is ZZ Start
DO $$
DECLARE v_code text;
BEGIN
    SELECT code INTO v_code FROM latam_v3.usp_rospbu_invoice_create_batch(pg_temp.ctx('mod'), pg_temp.ctx('ua'),
        jsonb_build_array(jsonb_build_object('row_no', 1, 'invoice_code', 'ZZWF-C1', 'reception_date', current_date)));
    ASSERT (SELECT status FROM latam_v3.rospbu_invoices WHERE invoice_code = 'ZZWF-C1') = 'ZZ Start', 'no status = initial state';
    PERFORM latam_v3.usp_rospbu_invoice_create_batch(pg_temp.ctx('mod'), pg_temp.ctx('ua'),
        jsonb_build_array(jsonb_build_object('row_no', 1, 'invoice_code', 'ZZWF-C2', 'reception_date', current_date, 'status', 'zz start')));
    ASSERT (SELECT status FROM latam_v3.rospbu_invoices WHERE invoice_code = 'ZZWF-C2') = 'ZZ Start', 'initial state accepted case-insensitively';
    BEGIN
        PERFORM latam_v3.usp_rospbu_invoice_create_batch(pg_temp.ctx('mod'), pg_temp.ctx('ua'),
            jsonb_build_array(jsonb_build_object('row_no', 1, 'invoice_code', 'ZZWF-C3', 'reception_date', current_date, 'status', 'ZZ Done')));
        RAISE EXCEPTION 'expected CA400 for a non-initial status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_rospbu_invoice_create_batch(pg_temp.ctx('mod'), pg_temp.ctx('ua'),
            jsonb_build_array(jsonb_build_object('row_no', 1, 'invoice_code', 'ZZWF-C4', 'reception_date', current_date, 'status', 'Pending')));
        RAISE EXCEPTION 'expected CA400 for the old Pending constant';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    ASSERT latam_v3.ufn_workflow_initial_status(pg_temp.ctx('app'), NULL) = 'ZZ Start', 'initial status helper';
END $$;

-- 15c. Process deactivation takes the id the list shows (B2 REQUEST 3)
DO $$
DECLARE v_proc uuid; v_shown uuid;
BEGIN
    INSERT INTO latam_v3.app_processes (code, name) VALUES ('ZZWF-P', 'ZZ WF Process') RETURNING id INTO v_proc;
    PERFORM latam_v3.usp_application_process_save('ZZWF', v_proc, 10, pg_temp.ctx('ua'));
    SELECT id INTO v_shown FROM latam_v3.usp_application_process_list('ZZWF');
    ASSERT v_shown = v_proc, 'list shows the process id';
    PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'process', v_shown, false, pg_temp.ctx('ua'));
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.usp_application_process_list('ZZWF')), 'process deactivated by the listed id';
    ASSERT (SELECT is_active FROM latam_v3.usp_application_process_list('ZZWF', true) WHERE id = v_proc) = false, 'include-inactive row says is_active = false (H-BE-DB-001)';
    PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'process', v_shown, true, pg_temp.ctx('ua'));
    ASSERT (SELECT count(*) FROM latam_v3.usp_application_process_list('ZZWF')) = 1, 'process re-activated';
    ASSERT (SELECT is_active FROM latam_v3.usp_application_process_list('ZZWF', true) WHERE id = v_proc), 'active row says is_active = true';
    ASSERT (SELECT is_active FROM latam_v3.usp_application_process_save('ZZWF', v_proc, 20, NULL)), 'save returns is_active';
    BEGIN
        PERFORM latam_v3.usp_workflow_config_set_active('ZZWF', 'process', gen_random_uuid(), false, NULL);
        RAISE EXCEPTION 'expected CA404 for an unknown process';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL;
    END;
END $$;

-- ---- 16. Open-item decisions (H-OR-DB-002) ----
-- 16a. A user may be in several teams of one application; usp_app_member_list shows team + roles
DO $$
DECLARE v_add latam_v3.udt_team_member_result; v_links uuid[];
BEGIN
    v_add := latam_v3.usp_team_member_add(pg_temp.ctx('mod'), 'ZZ WF A', 'zzwf-a@example.com', 'zzwfa', 'ZZ WF Team B');
    ASSERT v_add.team = 'ZZ WF Team B', 'second team for the same user';
    BEGIN
        PERFORM latam_v3.usp_team_member_add(pg_temp.ctx('mod'), 'ZZ WF A', 'ZZWF-A@example.com', 'zzwfa', 'ZZ WF Team B');
        RAISE EXCEPTION 'expected CA409 for the same team twice';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    ASSERT (SELECT string_agg(team || ':' || array_to_string(role_codes, '+'), ',' ORDER BY team)
            FROM latam_v3.usp_app_member_list(pg_temp.ctx('mod'), NULL, NULL, 'zzwf-a@', 1, 20)) = 'ZZ WF Team A:TEAM_A,ZZ WF Team B:TEAM_B',
           'member list: one row per team with its roles';
    ASSERT (SELECT count(*) FROM latam_v3.usp_app_member_list(pg_temp.ctx('mod'), pg_temp.ctx('tb'))) = 2, 'filter by team: A (new link) and B';
    ASSERT (SELECT string_agg(email, ',' ORDER BY email) FROM latam_v3.usp_app_member_list(pg_temp.ctx('mod'), NULL, 'super')) = 'zzwf-s@example.com',
           'filter by role code (case-insensitive)';
    ASSERT (SELECT total_items FROM latam_v3.usp_app_member_list(pg_temp.ctx('mod'), NULL, NULL, NULL, 1, 2) LIMIT 1) = 5, 'paging total';
    -- user A now has team B's options too (several teams)
    ASSERT EXISTS (SELECT 1 FROM latam_v3.ufn_workflow_user_roles(pg_temp.ctx('app'), '{}'::jsonb, pg_temp.ctx('ua')) WHERE code = 'TEAM_B'),
           'user in two teams holds both team roles';
    PERFORM latam_v3.usp_team_member_remove(pg_temp.ctx('mod'), ARRAY[v_add.id]);
    ASSERT (SELECT count(*) FROM latam_v3.usp_app_member_list(pg_temp.ctx('mod'), NULL, NULL, 'zzwf-a@')) = 1, 'removing one team link keeps the other';
    BEGIN
        PERFORM latam_v3.usp_app_member_list(gen_random_uuid());
        RAISE EXCEPTION 'expected CA404 for an unknown module';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL;
    END;
END $$;

-- 16b. Closed is final: no options, no move, no rule out of a closed status
DO $$
DECLARE v_id uuid; v_ok latam_v3.udt_invoice_transition_result;
BEGIN
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-5', pg_temp.ctx('mod'), 10, current_date, 'ZZ Done', pg_temp.ctx('tb')) RETURNING id INTO v_id;
    BEGIN
        PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b'),
            'from_state_id', pg_temp.ctx('s_done'), 'to_state_id', pg_temp.ctx('s_start')), NULL);
        RAISE EXCEPTION 'expected CA400: a rule may not start from a closed status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    -- a fallback rule (no from status) still exists for team B? add one: it must not apply to the closed invoice
    PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b'),
        'owner_team_id', pg_temp.ctx('tb'), 'to_state_id', pg_temp.ctx('s_start'), 'source_ref', 'test'), NULL);
    ASSERT (SELECT string_agg(to_status, ',') FROM latam_v3.usp_workflow_options_get('ZZWF', v_id, pg_temp.ctx('ub'))) = 'ZZ Done',
           'closed invoice: current status only, even with a fallback rule';
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', v_id, NULL, 'ZZ Start', pg_temp.ctx('ub'), '{}', 1);
        RAISE EXCEPTION 'expected CA400 moving out of a closed status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        ASSERT SQLERRM LIKE 'This invoice is closed (ZZ Done)%', 'closed message: ' || SQLERRM;
    END;
    v_ok := latam_v3.usp_invoice_transition('ZZWF', v_id, NULL, 'ZZ Done', pg_temp.ctx('ub'), '{"comment": "note on a closed invoice"}', 1);
    ASSERT v_ok.status = 'ZZ Done', 'keeping the closed status with a comment is allowed';
END $$;

-- 16c. ROSPBU "any user -> Indexing" only for the owning team's role; a VIP-only user gets nothing
DO $$
DECLARE v_app uuid; v_mod uuid; v_status text; v_inv uuid; v_vip uuid; v_idx uuid;
BEGIN
    SELECT id INTO v_app FROM latam_v3.app_applications WHERE code = 'rospbu';
    IF v_app IS NULL OR NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE application_id = v_app AND code = 'VIP') THEN
        RETURN;
    END IF;
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_transitions t JOIN latam_v3.app_workflow_roles r ON r.id = t.actor_role_id
                       WHERE t.application_id = v_app AND r.role_kind = 'ANY_USER' AND t.is_active),
           'ROSPBU: no active ANY_USER rule';
    SELECT id INTO v_mod FROM latam_v3.app_modules WHERE application_id = v_app ORDER BY slug = 'rospbu' DESC, slug LIMIT 1;
    -- a non-closed status where neither the Indexing nor the VIP team has rules of its own
    SELECT s.status_code INTO v_status FROM latam_v3.app_workflow_states s
    WHERE s.application_id = v_app AND s.kind = 'STATUS' AND s.is_active AND NOT s.is_closed AND s.status_code <> 'Indexing'
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_transitions t JOIN latam_v3.app_workflow_roles r ON r.id = t.actor_role_id
                      WHERE t.from_state_id = s.id AND r.code IN ('INDEXING', 'VIP') AND t.is_active)
    ORDER BY s.sort_order LIMIT 1;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-vip', 'zzwf-vip@example.com', 'ZZ VIP') RETURNING id INTO v_vip;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-idx', 'zzwf-idx@example.com', 'ZZ IDX') RETURNING id INTO v_idx;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
    SELECT v_mod, t.id, u.id, u.name, u.email, u.username FROM latam_v3.app_teams t
    JOIN latam_v3.app_auth_users u ON (t.name, u.id) IN (('ROSPBU VIP Team', v_vip), ('ROSPBU Indexing Team', v_idx));
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-R1', v_mod, 10, current_date, v_status, (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU Indexing Team')) RETURNING id INTO v_inv;
    ASSERT (SELECT string_agg(to_status, ',') FROM latam_v3.usp_workflow_options_get('rospbu', v_inv, v_vip)) = v_status,
           'VIP-only user: current status only (' || v_status || ')';
    ASSERT EXISTS (SELECT 1 FROM latam_v3.usp_workflow_options_get('rospbu', v_inv, v_idx) WHERE to_status = 'Indexing' AND acting_role_code = 'INDEXING'),
           'owning Indexing team member may send it to Indexing';
END $$;

-- ---- 17. Reopen: the one data-driven exception to closed-is-final (H-OR-DB-003) ----
-- 17a. Generic: only a rule with reopens_closed leaves a closed status
DO $$
DECLARE v_id uuid; v_tr latam_v3.udt_workflow_transition_result; v_ok latam_v3.udt_invoice_transition_result;
BEGIN
    BEGIN
        PERFORM latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b'),
            'from_state_id', pg_temp.ctx('s_next'), 'to_state_id', pg_temp.ctx('s_start'), 'reopens_closed', true), NULL);
        RAISE EXCEPTION 'expected CA400: reopen on a rule whose from-status is not closed';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    v_tr := latam_v3.usp_workflow_transition_save('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b'),
        'from_state_id', pg_temp.ctx('s_done'), 'to_state_id', pg_temp.ctx('s_next'), 'reopens_closed', true, 'source_ref', 'test'), NULL);
    ASSERT v_tr.reopens_closed, 'reopen rule saved and returned with its flag';
    ASSERT (SELECT (transition ->> 'reopens_closed')::boolean FROM latam_v3.usp_workflow_transition_list('ZZWF', jsonb_build_object('actor_role_id', pg_temp.ctx('r_b')))
            WHERE transition ->> 'id' = v_tr.id::text), 'list shows the flag';
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-6', pg_temp.ctx('mod'), 10, current_date, 'ZZ Done', pg_temp.ctx('tb')) RETURNING id INTO v_id;
    -- team B: the fallback rule from 16b (to Start) stays hidden; only the reopen rule (to Next) is offered
    ASSERT (SELECT string_agg(to_status, ',' ORDER BY is_current DESC, to_status) FROM latam_v3.usp_workflow_options_get('ZZWF', v_id, pg_temp.ctx('ub')))
           = 'ZZ Done,ZZ Next', 'closed invoice: current + the reopen rule only';
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('ZZWF', v_id, NULL, 'ZZ Start', pg_temp.ctx('ub'), '{}', 1);
        RAISE EXCEPTION 'expected CA400 for a non-reopen move out of a closed status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN
        ASSERT SQLERRM LIKE 'This invoice is closed%', 'closed message: ' || SQLERRM;
    END;
    BEGIN   -- team A holds no reopen rule
        PERFORM latam_v3.usp_invoice_transition('ZZWF', v_id, v_tr.id, NULL, pg_temp.ctx('ua'), '{}', 1);
        RAISE EXCEPTION 'expected CA400 for another role';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    v_ok := latam_v3.usp_invoice_transition('ZZWF', v_id, v_tr.id, NULL, pg_temp.ctx('ub'), '{}', 1);
    ASSERT v_ok.status = 'ZZ Next' AND v_ok.row_version = 2, 'reopen move applied';
END $$;

-- 17b. ROSPBU data: Super User Rejected / Completed -> Pending VIP only; other roles and other targets refused
DO $$
DECLARE v_app uuid; v_mod uuid; v_su uuid; v_idx uuid; v_rej uuid; v_com uuid; v_ok latam_v3.udt_invoice_transition_result;
BEGIN
    SELECT id INTO v_app FROM latam_v3.app_applications WHERE code = 'rospbu';
    IF v_app IS NULL OR NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE application_id = v_app AND code = 'SUPER_USER') THEN
        RETURN;
    END IF;
    ASSERT (SELECT string_agg(fs.status_code || '>' || ts.status_code, ',' ORDER BY fs.status_code)
            FROM latam_v3.app_workflow_transitions t JOIN latam_v3.app_workflow_states fs ON fs.id = t.from_state_id JOIN latam_v3.app_workflow_states ts ON ts.id = t.to_state_id
            WHERE t.reopens_closed AND t.is_active AND t.application_id = v_app) = 'Completed>Pending VIP,Rejected>Pending VIP',
           'ROSPBU: exactly the two reopen rules';
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_transitions t JOIN latam_v3.app_applications a ON a.id = t.application_id
                       WHERE t.reopens_closed AND a.code IN ('GP', 'sjo')), 'GP / SJO: no reopen rules';
    SELECT id INTO v_mod FROM latam_v3.app_modules WHERE application_id = v_app ORDER BY slug = 'rospbu' DESC, slug LIMIT 1;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-su', 'zzwf-su@example.com', 'ZZ SU') RETURNING id INTO v_su;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzwf-idx2', 'zzwf-idx2@example.com', 'ZZ IDX2') RETURNING id INTO v_idx;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
    SELECT v_mod, t.id, u.id, u.name, u.email, u.username FROM latam_v3.app_teams t
    JOIN latam_v3.app_auth_users u ON (t.name, u.id) IN (('ROSPBU Super User', v_su), ('ROSPBU Indexing Team', v_idx));
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-R2', v_mod, 10, current_date, 'Rejected', (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU Indexing Team')) RETURNING id INTO v_rej;
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZWF-R3', v_mod, 10, current_date, 'Completed', (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU Indexing Team')) RETURNING id INTO v_com;
    ASSERT (SELECT string_agg(to_status, ',' ORDER BY is_current DESC) FROM latam_v3.usp_workflow_options_get('rospbu', v_rej, v_su)) = 'Rejected,Pending VIP',
           'Super User on Rejected: current + Pending VIP';
    ASSERT (SELECT string_agg(to_status, ',' ORDER BY is_current DESC) FROM latam_v3.usp_workflow_options_get('rospbu', v_com, v_su)) = 'Completed,Pending VIP',
           'Super User on Completed: current + Pending VIP';
    ASSERT (SELECT string_agg(to_status, ',') FROM latam_v3.usp_workflow_options_get('rospbu', v_rej, v_idx)) = 'Rejected',
           'Indexing team (owner) on Rejected: current only';
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('rospbu', v_rej, NULL, 'Indexing', v_su, '{}', 1);
        RAISE EXCEPTION 'expected CA400: Super User Rejected -> Indexing';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_invoice_transition('rospbu', v_rej, NULL, 'Pending VIP', v_idx, '{}', 1);
        RAISE EXCEPTION 'expected CA400: another role cannot reopen';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    v_ok := latam_v3.usp_invoice_transition('rospbu', v_rej, NULL, 'Pending VIP', v_su, '{}', 1);
    ASSERT v_ok.status = 'Pending VIP' AND v_ok.team_id = (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU VIP Team'),
           'Rejected -> Pending VIP, handed to the VIP team';
    v_ok := latam_v3.usp_invoice_transition('rospbu', v_com, NULL, 'Pending VIP', v_su, '{}', 1);
    ASSERT v_ok.status = 'Pending VIP', 'Completed -> Pending VIP';
END $$;

-- ---- 14. Reference data (only when the seeded applications exist) ----
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM latam_v3.app_applications WHERE code = 'GP') THEN
        ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_state_list('GP', 'STATUS')) = 34, 'GP: 34 statuses';
        ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_state_list('GP', 'STAGE')) = 31, 'GP: 31 stages';
        ASSERT (SELECT total_items FROM latam_v3.usp_workflow_transition_list('GP') LIMIT 1) > 100, 'GP transitions loaded';
        ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_transitions t JOIN latam_v3.app_applications a ON a.id = t.application_id
                           WHERE a.code IN ('GP', 'sjo', 'rospbu') AND t.source_ref IS NULL
                             AND t.created_by IS NULL), 'every reference row has a source (rows made in the admin screens have a creator)';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_applications WHERE code = 'rospbu') THEN
        ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_state_list('rospbu', 'STATUS')) = 25, 'ROSPBU: 25 statuses (sandbox Estado picklist)';
        ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_role_list('rospbu')) = 11, 'ROSPBU: 11 roles';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_applications WHERE code = 'sjo') THEN
        ASSERT (SELECT count(*) FROM latam_v3.usp_workflow_state_list('sjo', 'STATUS')) = 14, 'SJO: 14 statuses';
    END IF;
END $$;

ROLLBACK;

\echo 'test_workflow_engine: all assertions passed (rolled back).'
