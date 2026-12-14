-- =====================================================================
-- Database tests for field access with conditions / REQUIRED (H-OR-DB-004, common/workflow).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_field_access.sql
-- Creates its own test application (code ZZFA, invoices in the rospbu schema), processes, statuses, teams,
-- users and roles. Covers:
--   1 save / list: REQUIRED, condition, source, source_note, is_provisional; condition validation (CA400);
--     two rules that differ only by condition; same condition twice (CA409)
--   2 condition match / no match: process, status list, ownerTeam, fieldSet, fieldEmpty, fieldIn, not
--   3 most-specific order with conditions; inactive rule ignored; default rows (is_default)
--   4 Super User: owning team's rules, own rule beats the inherited one
--   5 GP seed (only when GP is seeded): counts, a few real rules, seed re-run is idempotent
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

CREATE TEMP TABLE t_ctx (k text PRIMARY KEY, v uuid) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.ctx(p_k text) RETURNS uuid LANGUAGE sql AS $$ SELECT v FROM t_ctx WHERE k = p_k $$;
CREATE OR REPLACE FUNCTION pg_temp.fa(p_app text, p_inv text, p_user text, p_field text, p_screen text DEFAULT 'invoice_details')
RETURNS text LANGUAGE sql AS $$
    SELECT access || CASE WHEN is_default THEN '*' ELSE '' END
    FROM latam_v3.usp_field_access_get(p_app, pg_temp.ctx(p_inv), pg_temp.ctx(p_user), p_screen) WHERE field_key = p_field
$$;

-- ---- Setup ----
DO $$
DECLARE
    v_app uuid; v_mod uuid; v_ta uuid; v_tb uuid; v_ts uuid; v_p1 uuid; v_p2 uuid;
    v_ua uuid; v_ub uuid; v_us uuid; v_un uuid; v_id uuid;
BEGIN
    INSERT INTO latam_v3.app_applications (code, name, description, db_schema) VALUES ('ZZFA', 'ZZ Field Access Test', 'test only', 'rospbu')
    RETURNING id INTO v_app;
    INSERT INTO latam_v3.app_modules (application_id, slug, name, invoice_prefix) VALUES (v_app, 'zz-fa', 'ZZ Field Access', 'ZZFA')
    RETURNING id INTO v_mod;
    INSERT INTO latam_v3.app_statuses (code, name, sort_order) VALUES ('ZZFA Open', 'ZZFA Open', 911), ('ZZFA Hold', 'ZZFA Hold', 912);
    INSERT INTO latam_v3.app_processes (code, name) VALUES ('ZZFA-P1', 'ZZFA Process One') RETURNING id INTO v_p1;
    INSERT INTO latam_v3.app_processes (code, name) VALUES ('ZZFA-P2', 'ZZFA Process Two') RETURNING id INTO v_p2;
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ FA Team A') RETURNING id INTO v_ta;
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ FA Team B') RETURNING id INTO v_tb;
    INSERT INTO latam_v3.app_teams (name) VALUES ('ZZ FA Super') RETURNING id INTO v_ts;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-a', 'zzfa-a@example.com', 'ZZ FA A') RETURNING id INTO v_ua;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-b', 'zzfa-b@example.com', 'ZZ FA B') RETURNING id INTO v_ub;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-s', 'zzfa-s@example.com', 'ZZ FA S') RETURNING id INTO v_us;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-n', 'zzfa-n@example.com', 'ZZ FA N') RETURNING id INTO v_un;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES
        (v_mod, v_ta, v_ua, 'ZZ FA A', 'zzfa-a@example.com', 'zzfaa'),
        (v_mod, v_tb, v_ub, 'ZZ FA B', 'zzfa-b@example.com', 'zzfab'),
        (v_mod, v_ts, v_us, 'ZZ FA S', 'zzfa-s@example.com', 'zzfas');
    INSERT INTO t_ctx VALUES ('app', v_app), ('mod', v_mod), ('ta', v_ta), ('tb', v_tb), ('ts', v_ts), ('p1', v_p1), ('p2', v_p2),
                             ('ua', v_ua), ('ub', v_ub), ('us', v_us), ('un', v_un);

    INSERT INTO t_ctx VALUES ('r_a', (latam_v3.usp_workflow_role_save('ZZFA', jsonb_build_object('code', 'TEAM_A', 'name', 'Team A', 'role_kind', 'TEAM', 'team_id', v_ta, 'precedence', 50), NULL)).id);
    INSERT INTO t_ctx VALUES ('r_b', (latam_v3.usp_workflow_role_save('ZZFA', jsonb_build_object('code', 'TEAM_B', 'name', 'Team B', 'role_kind', 'TEAM', 'team_id', v_tb, 'precedence', 50), NULL)).id);
    INSERT INTO t_ctx VALUES ('r_s', (latam_v3.usp_workflow_role_save('ZZFA', jsonb_build_object('code', 'SUPER', 'name', 'Super', 'role_kind', 'SUPER_USER', 'team_id', v_ts, 'precedence', 90, 'inherits_owner_team_rules', true), NULL)).id);
    INSERT INTO t_ctx VALUES ('s_open', (latam_v3.usp_workflow_state_save('ZZFA', '{"status_code": "ZZFA Open", "is_initial": true}', NULL)).id);
    INSERT INTO t_ctx VALUES ('s_hold', (latam_v3.usp_workflow_state_save('ZZFA', '{"status_code": "ZZFA Hold"}', NULL)).id);

    -- i1: P1, Open, team A, USD, credit note, order_type unset (rospbu has no order_type: use po_number / notes columns)
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id, currency_code, credit_note)
    VALUES ('ZZFA-1', v_mod, 10, current_date, 'ZZFA Open', v_ta, v_p1, 'USD', true) RETURNING id INTO v_id;
    INSERT INTO t_ctx VALUES ('i1', v_id);
    -- i2: P2, Hold, team B, ARS, no credit note
    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id, currency_code)
    VALUES ('ZZFA-2', v_mod, 20, current_date, 'ZZFA Hold', v_tb, v_p2, 'ARS') RETURNING id INTO v_id;
    INSERT INTO t_ctx VALUES ('i2', v_id);
END $$;

-- ---- 1. Save / list / validation ----
DO $$
DECLARE v_r latam_v3.udt_field_access_rule_result;
BEGIN
    v_r := latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'amount', 'access', 'required', 'role_id', pg_temp.ctx('r_a'),
             'condition', '{"process": ["zzfa-p1"]}'::jsonb, 'source', 'page_logic', 'source_ref', 'T-1', 'source_note', 'SF text',
             'is_provisional', true), NULL);
    ASSERT v_r.access = 'REQUIRED' AND v_r.condition = '{"process": ["zzfa-p1"]}'::jsonb AND v_r.source = 'page_logic'
           AND v_r.source_note = 'SF text' AND v_r.is_provisional, 'REQUIRED rule saved with the new columns';
    INSERT INTO t_ctx VALUES ('rule_req', v_r.id);
    -- same field / role / status, different condition: allowed
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'amount', 'access', 'READ_ONLY', 'role_id', pg_temp.ctx('r_a')), NULL);
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'amount', 'access', 'HIDDEN', 'role_id', pg_temp.ctx('r_a'),
                 'condition', '{"process": ["zzfa-p1"]}'::jsonb), NULL);
        RAISE EXCEPTION 'expected CA409 for the same condition twice';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL;
    END;
    -- validation
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "condition": {"color": ["red"]}}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown condition key';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "condition": {"fieldSet": "no_such_column"}}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown column';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "condition": {"status": ["ZZFA Nowhere"]}}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown status';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "condition": {"ownerTeam": ["No Such Team"]}}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown team';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "condition": {"not": {"process": ["NOPE"]}}}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown process inside not';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    BEGIN
        PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "amount", "access": "EDITABLE", "source": "guess"}', NULL);
        RAISE EXCEPTION 'expected CA400 for an unknown source';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL;
    END;
    -- partial update keeps condition; JSON null clears it
    v_r := latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('id', pg_temp.ctx('rule_req'), 'source_note', 'edited'), NULL);
    ASSERT v_r.condition IS NOT NULL AND v_r.access = 'REQUIRED' AND v_r.source = 'page_logic', 'partial update keeps condition / source';
    ASSERT (SELECT total_items FROM latam_v3.usp_field_access_rule_list('ZZFA', '{"source": "page_logic"}') LIMIT 1) = 1, 'list filter source';
    ASSERT (SELECT (rule ->> 'is_provisional')::boolean FROM latam_v3.usp_field_access_rule_list('ZZFA', '{"is_provisional": true}') LIMIT 1),
           'list returns is_provisional';
    ASSERT (SELECT rule -> 'condition' FROM latam_v3.usp_field_access_rule_list('ZZFA', '{"source": "page_logic"}') LIMIT 1) = '{"process": ["zzfa-p1"]}'::jsonb,
           'list returns the condition';
END $$;

-- ---- 2. Condition match / no match ----
DO $$
DECLARE
    v_i1 jsonb := latam_v3.ufn_workflow_invoice_get((SELECT a FROM latam_v3.app_applications a WHERE code = 'ZZFA'), pg_temp.ctx('i1'));
BEGIN
    ASSERT latam_v3.ufn_field_access_condition_match(NULL, v_i1, 'ZZFA-P1', 'x', 'ZZ FA Team A'), 'NULL = always';
    ASSERT latam_v3.ufn_field_access_condition_match('{"process": ["ZZFA Process One"]}', v_i1, 'ZZFA-P1', 'ZZFA Process One', NULL), 'process by name';
    ASSERT NOT latam_v3.ufn_field_access_condition_match('{"process": ["ZZFA-P2"]}', v_i1, 'ZZFA-P1', 'ZZFA Process One', NULL), 'other process';
    ASSERT latam_v3.ufn_field_access_condition_match('{"status": ["zzfa hold", "ZZFA Open"]}', v_i1, NULL, NULL, NULL), 'status list, any case';
    ASSERT NOT latam_v3.ufn_field_access_condition_match('{"status": ["ZZFA Hold"]}', v_i1, NULL, NULL, NULL), 'status no match';
    ASSERT latam_v3.ufn_field_access_condition_match('{"ownerTeam": ["zz fa team a"]}', v_i1, NULL, NULL, 'ZZ FA Team A'), 'owner team';
    ASSERT NOT latam_v3.ufn_field_access_condition_match('{"ownerTeam": ["ZZ FA Team B"]}', v_i1, NULL, NULL, 'ZZ FA Team A'), 'owner team no match';
    ASSERT latam_v3.ufn_field_access_condition_match('{"fieldSet": "credit_note"}', v_i1, NULL, NULL, NULL), 'fieldSet true boolean';
    ASSERT latam_v3.ufn_field_access_condition_match('{"fieldEmpty": ["po_number", "notes"]}', v_i1, NULL, NULL, NULL), 'fieldEmpty list';
    ASSERT NOT latam_v3.ufn_field_access_condition_match('{"fieldEmpty": "currency_code"}', v_i1, NULL, NULL, NULL), 'fieldEmpty no match';
    ASSERT latam_v3.ufn_field_access_condition_match('{"fieldIn": {"currency_code": ["usd", "EUR"]}}', v_i1, NULL, NULL, NULL), 'fieldIn';
    ASSERT latam_v3.ufn_field_access_condition_match('{"not": {"fieldIn": {"currency_code": ["ARS"]}}}', v_i1, NULL, NULL, NULL), 'not';
    ASSERT NOT latam_v3.ufn_field_access_condition_match('{"status": ["ZZFA Open"], "fieldIn": {"currency_code": ["ARS"]}}', v_i1, NULL, NULL, NULL),
           'all keys must hold';
END $$;

-- ---- 3. Most-specific order, inactive, defaults (i1: P1 / Open / team A / USD; i2: P2 / Hold / team B / ARS) ----
DO $$
BEGIN
    -- amount, from block 1: TEAM_A + {process P1} REQUIRED, TEAM_A READ_ONLY
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ua', 'amount') = 'REQUIRED', 'role rule with a matching condition beats role rule without';
    UPDATE latam_v3.rospbu_invoices SET process_id = pg_temp.ctx('p2') WHERE id = pg_temp.ctx('i1');
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ua', 'amount') = 'READ_ONLY', 'condition no longer matches: plain role rule';
    UPDATE latam_v3.rospbu_invoices SET process_id = pg_temp.ctx('p1') WHERE id = pg_temp.ctx('i1');
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ub', 'amount') = 'READ_ONLY*', 'no rule for team B: configured field returned as default';
    ASSERT pg_temp.fa('ZZFA', 'i1', 'un', 'amount') = 'READ_ONLY*', 'user without team: default';

    -- currency_code: role NULL + condition < role; role + status beats role + condition
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', '{"field_key": "currency_code", "access": "EDITABLE", "condition": {"fieldIn": {"currency_code": ["USD"]}}}', NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'currency_code', 'access', 'HIDDEN', 'role_id', pg_temp.ctx('r_b')), NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'currency_code', 'access', 'READ_ONLY', 'role_id', pg_temp.ctx('r_a'),
             'condition', '{"ownerTeam": ["ZZ FA Team A"], "process": ["ZZFA-P1"]}'::jsonb), NULL);
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'currency_code', 'access', 'REQUIRED', 'role_id', pg_temp.ctx('r_a'),
             'state_id', pg_temp.ctx('s_open')), NULL);
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ua', 'currency_code') = 'REQUIRED', 'role + status beats role + condition';
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ub', 'currency_code') = 'HIDDEN', 'role beats no-role with condition';
    ASSERT pg_temp.fa('ZZFA', 'i1', 'un', 'currency_code') = 'EDITABLE', 'no-role rule with matching condition';
    ASSERT pg_temp.fa('ZZFA', 'i2', 'un', 'currency_code') = 'READ_ONLY*', 'no-role rule, condition fails (ARS): default';
    UPDATE latam_v3.rospbu_invoices SET status = 'ZZFA Hold' WHERE id = pg_temp.ctx('i1');
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ua', 'currency_code') = 'READ_ONLY', 'status rule gone: role + 2-key condition';
    UPDATE latam_v3.rospbu_invoices SET status = 'ZZFA Open' WHERE id = pg_temp.ctx('i1');

    -- inactive rule ignored
    UPDATE latam_v3.app_field_access_rules SET is_active = false
     WHERE field_key = 'currency_code' AND state_id = pg_temp.ctx('s_open') AND application_id = pg_temp.ctx('app');
    ASSERT pg_temp.fa('ZZFA', 'i1', 'ua', 'currency_code') = 'READ_ONLY', 'inactive rule ignored';
END $$;

-- ---- 4. Super User ----
DO $$
BEGIN
    -- i2 is owned by team B: the Super User gets team B's HIDDEN rule on currency_code
    ASSERT pg_temp.fa('ZZFA', 'i2', 'us', 'currency_code') = 'HIDDEN', 'Super User gets the owning team''s rule';
    -- an own SUPER rule with the same specificity beats the inherited one
    PERFORM latam_v3.usp_field_access_rule_save('ZZFA', jsonb_build_object('field_key', 'currency_code', 'access', 'EDITABLE', 'role_id', pg_temp.ctx('r_s')), NULL);
    ASSERT pg_temp.fa('ZZFA', 'i2', 'us', 'currency_code') = 'EDITABLE', 'own Super User rule beats the inherited team rule';
    ASSERT pg_temp.fa('ZZFA', 'i2', 'ub', 'currency_code') = 'HIDDEN', 'team B unchanged';
END $$;

-- ---- 5. GP seed (only when GP is seeded) ----
CREATE TEMP TABLE t_gp_count ON COMMIT DROP AS
SELECT count(*) AS n FROM latam_v3.app_field_access_rules f JOIN latam_v3.app_applications a ON a.id = f.application_id
WHERE a.code = 'GP' AND f.source = 'page_logic';

\ir ../common/workflow/reference/field_access_reference_gp.sql

DO $$
DECLARE
    v_gp latam_v3.app_applications;
    v_mod uuid; v_u uuid; v_np uuid; v_inv uuid;
    v_soe uuid := (SELECT id FROM latam_v3.app_processes WHERE code = 'SOE');
    v_jde uuid := (SELECT id FROM latam_v3.app_processes WHERE code = 'JDE');
    v_glu uuid := (SELECT id FROM latam_v3.app_processes WHERE code = 'GLUCOVIL');
    v_rec uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'GP Reception Team');
    v_proc uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'GP Processing Team');
BEGIN
    SELECT * INTO v_gp FROM latam_v3.app_applications WHERE code = 'GP';
    IF v_gp.id IS NULL THEN
        RAISE NOTICE 'GP not seeded: block 5 skipped';
        RETURN;
    END IF;
    ASSERT (SELECT count(*) FROM latam_v3.app_field_access_rules WHERE application_id = v_gp.id AND source = 'page_logic')
           = (SELECT n FROM t_gp_count), 'seed re-run is idempotent';
    ASSERT (SELECT count(*) FROM latam_v3.app_field_access_rules WHERE application_id = v_gp.id AND source = 'page_logic' AND is_provisional) >= 700,
           'GP page-logic rules seeded as provisional';
    ASSERT EXISTS (SELECT 1 FROM latam_v3.app_field_access_rules WHERE application_id = v_gp.id AND source = 'page_logic' AND NOT is_active),
           'not-expressible rules seeded inactive';
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_field_access_rules WHERE application_id = v_gp.id AND source = 'page_logic' AND source_ref IS NULL),
           'every seeded rule has a source_ref';

    v_mod := (SELECT m.id FROM latam_v3.app_modules m WHERE m.application_id = v_gp.id ORDER BY m.slug LIMIT 1);
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-gp-rec', 'zzfa-gp-rec@example.com', 'ZZ FA GP Rec') RETURNING id INTO v_u;
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-gp-none', 'zzfa-gp-none@example.com', 'ZZ FA GP None') RETURNING id INTO v_np;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
    VALUES (v_mod, v_rec, v_u, 'ZZ FA GP Rec', 'zzfa-gp-rec@example.com', 'zzfagprec');
    INSERT INTO t_ctx VALUES ('gp_rec', v_u), ('gp_none', v_np);

    -- SOE, Received, owned by Reception, USD
    INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id, currency_code)
    VALUES ('ZZFA-GP-1', v_mod, 1, current_date, 'Received', v_rec, v_soe, 'USD') RETURNING id INTO v_inv;
    INSERT INTO t_ctx VALUES ('g1', v_inv);
    ASSERT pg_temp.fa('GP', 'g1', 'gp_rec', 'due_date_invoice') = 'EDITABLE', 'GP SOE: Reception edits Due Date (GP-R0216)';
    ASSERT pg_temp.fa('GP', 'g1', 'gp_rec', 'vendor_id') LIKE 'READ_ONLY%', 'GP SOE: vendor name read-only';
    ASSERT pg_temp.fa('GP', 'g1', 'gp_none', 'nro_de_o6') = 'HIDDEN', 'GP SOE: Nro de O6 hidden unless Order Type ON (GP-R0250)';
    UPDATE latam_v3.gpp_invoices SET order_type = 'ON' WHERE id = v_inv;
    ASSERT pg_temp.fa('GP', 'g1', 'gp_none', 'nro_de_o6') = 'HIDDEN*',
           'GP SOE: Order Type ON, but the "No user" block does not draw Nro de O6: screen default HIDDEN (H-OR-DB-006)';

    -- JDE, ARS: exchange rate editable for Reception only with USD / EUR
    INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id, currency_code)
    VALUES ('ZZFA-GP-2', v_mod, 1, current_date, 'Received', v_rec, v_jde, 'ARS') RETURNING id INTO v_inv;
    INSERT INTO t_ctx VALUES ('g2', v_inv);
    ASSERT pg_temp.fa('GP', 'g2', 'gp_rec', 'exchange_rate') = 'READ_ONLY', 'GP JDE ARS: exchange rate shown (Reception block), not editable';
    UPDATE latam_v3.gpp_invoices SET currency_code = 'USD' WHERE id = v_inv;
    ASSERT pg_temp.fa('GP', 'g2', 'gp_rec', 'exchange_rate') = 'EDITABLE', 'GP JDE USD: exchange rate editable (GP-R0080)';

    -- Glucovil: Reception must fill CUIT; Rejected: reject reason read-only for no-team user
    INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id)
    VALUES ('ZZFA-GP-3', v_mod, 1, current_date, 'Received', v_rec, v_glu) RETURNING id INTO v_inv;
    INSERT INTO t_ctx VALUES ('g3', v_inv);
    ASSERT pg_temp.fa('GP', 'g3', 'gp_rec', 'cuit') = 'REQUIRED', 'GP Glucovil: Reception must fill CUIT (GP-R0136)';
    UPDATE latam_v3.gpp_invoices SET status = 'Rejected', team_id = v_proc WHERE id = v_inv;
    ASSERT pg_temp.fa('GP', 'g3', 'gp_none', 'reject_reason') = 'READ_ONLY', 'GP Glucovil Rejected: no-team user reads reject reason';
    ASSERT pg_temp.fa('GP', 'g3', 'gp_rec', 'reject_reason') = 'EDITABLE', 'GP Glucovil Rejected: other teams edit reject reason (GP-R0152)';

    -- H-OR-DB-006 visibility: Super User sees the owner team's block (branch_plant: on the JDE page only the Processing block
    -- draws it for these personas, and no Super User / no-team rule touches it)
    IF EXISTS (SELECT 1 FROM latam_v3.app_field_access_screens s WHERE s.application_id = v_gp.id AND s.screen = 'invoice_details') THEN
        INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzfa-gp-su', 'zzfa-gp-su@example.com', 'ZZ FA GP SU') RETURNING id INTO v_u;
        INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
        SELECT v_mod, t.id, v_u, 'ZZ FA GP SU', 'zzfa-gp-su@example.com', 'zzfagpsu' FROM latam_v3.app_teams t WHERE t.name = 'GP Super User';
        INSERT INTO t_ctx VALUES ('gp_su', v_u);
        UPDATE latam_v3.gpp_invoices SET team_id = v_proc WHERE id = pg_temp.ctx('g2');
        ASSERT pg_temp.fa('GP', 'g2', 'gp_su', 'branch_plant') NOT LIKE 'HIDDEN%', 'GP JDE owned by Processing: Super User sees the Processing block';
        UPDATE latam_v3.gpp_invoices SET team_id = (SELECT id FROM latam_v3.app_teams WHERE name = 'GP Associator Team') WHERE id = pg_temp.ctx('g2');
        ASSERT pg_temp.fa('GP', 'g2', 'gp_su', 'branch_plant') LIKE 'HIDDEN%', 'GP JDE owned by a team with no block: Super User own block only';
        ASSERT pg_temp.fa('GP', 'g2', 'gp_none', 'branch_plant') = 'HIDDEN*', 'GP: no-team user, field outside the shared part: default HIDDEN';
        ASSERT pg_temp.fa('GP', 'g2', 'gp_rec', 'email_subject') = 'HIDDEN*', 'GP: field on no Salesforce page: HIDDEN for team users';
    END IF;
END $$;

ROLLBACK;

\echo 'test_field_access: all assertions passed (rolled back).'
