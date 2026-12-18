-- =====================================================================
-- Workflow reference data: shared helpers (session temp objects, used by workflow_reference_*.sql)
-- pg_temp.wf_ref holds the transition rows of one application; pg_temp.wf_add adds one row per target
-- status in p_to; _reference_load.sql resolves codes / names and inserts what is missing.
-- =====================================================================
DROP TABLE IF EXISTS pg_temp.wf_ref;
CREATE TEMP TABLE wf_ref (
    seq         serial,
    role        text NOT NULL,      -- latam_v3.app_workflow_roles.code
    from_status text,               -- status code, NULL = any
    process     text,               -- latam_v3.app_processes.code, NULL = any
    path        text,               -- NORMAL / TURN_DOWN / NULL
    owner_team  text,               -- team name, '=team' = the actor role's team, NULL = any
    action      text NOT NULL,
    to_status   text NOT NULL,
    to_stage    text,               -- GP stage code
    next_team   text,               -- team name, '=default' = default owner of to_status, NULL = unchanged
    guards      text[] NOT NULL DEFAULT '{}',
    assignee    text,               -- ASSIGNEE role code required
    clears      text[] NOT NULL DEFAULT '{}',
    src         text NOT NULL,
    notes       text
);

CREATE OR REPLACE FUNCTION pg_temp.wf_add(
    p_role text, p_from text, p_to text[], p_src text,
    p_process text DEFAULT NULL, p_path text DEFAULT NULL, p_owner text DEFAULT NULL,
    p_action text DEFAULT 'STATUS_CHANGE', p_stage text DEFAULT NULL, p_next text DEFAULT NULL,
    p_guards text[] DEFAULT '{}', p_assignee text DEFAULT NULL, p_clears text[] DEFAULT '{}', p_notes text DEFAULT NULL)
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO wf_ref (role, from_status, process, path, owner_team, action, to_status, to_stage, next_team,
                        guards, assignee, clears, src, notes)
    SELECT p_role, p_from, p_process, p_path, p_owner, p_action, s, p_stage, p_next, p_guards, p_assignee, p_clears, p_src, p_notes
    FROM unnest(p_to) WITH ORDINALITY AS u (s, ord)
    ORDER BY ord;
$$;

-- Status vocabulary (latam_v3.app_statuses): add missing codes; color by meaning
CREATE OR REPLACE FUNCTION pg_temp.wf_status(p_codes text[])
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO latam_v3.app_statuses (code, name, color, sort_order)
    SELECT s, s,
           CASE WHEN s IN ('Rejected', 'Rechazado', 'Facturas a rechazar') THEN 'danger'
                WHEN s IN ('Completed', 'Converted', 'Payed', 'Approved', 'Approved by BU') THEN 'success'
                WHEN s ILIKE 'pending%' OR s ILIKE '%exception%' OR s ILIKE 'error%' THEN 'warning'
                ELSE 'info' END,
           100 + ord::integer
    FROM unnest(p_codes) WITH ORDINALITY AS u (s, ord)
    WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses st WHERE lower(st.code) = lower(s) OR lower(st.name) = lower(s));
$$;

-- Teams (latam_v3.app_teams by name) linked to the application
CREATE OR REPLACE FUNCTION pg_temp.wf_teams(p_app text, p_teams text[], p_types text[])
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO latam_v3.app_teams (name, sort_order)
    SELECT t, 200 + ord::integer FROM unnest(p_teams) WITH ORDINALITY AS u (t, ord)
    WHERE EXISTS (SELECT 1 FROM latam_v3.app_applications WHERE code = p_app)
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams x WHERE lower(x.name) = lower(t));
    INSERT INTO latam_v3.app_application_teams (application_id, team_id, team_type, sort_order)
    SELECT a.id, tm.id, p_types[u.ord], u.ord::integer * 10
    FROM unnest(p_teams) WITH ORDINALITY AS u (t, ord)
    JOIN latam_v3.app_teams tm ON lower(tm.name) = lower(u.t)
    JOIN latam_v3.app_applications a ON a.code = p_app
    ON CONFLICT (application_id, team_id) DO NOTHING;
$$;

-- Processes / invoice types (latam_v3.app_processes by code) linked to the application
CREATE OR REPLACE FUNCTION pg_temp.wf_processes(p_app text, p_codes text[], p_names text[])
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO latam_v3.app_processes (code, name, sort_order)
    SELECT c, p_names[ord], 200 + ord::integer FROM unnest(p_codes) WITH ORDINALITY AS u (c, ord)
    WHERE EXISTS (SELECT 1 FROM latam_v3.app_applications WHERE code = p_app)
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_processes p WHERE lower(p.code) = lower(c) OR lower(p.name) = lower(p_names[ord]));
    INSERT INTO latam_v3.app_application_processes (application_id, process_id, sort_order)
    SELECT a.id, p.id, u.ord::integer * 10
    FROM unnest(p_codes) WITH ORDINALITY AS u (c, ord)
    JOIN latam_v3.app_processes p ON lower(p.code) = lower(u.c)
    JOIN latam_v3.app_applications a ON a.code = p_app
    ON CONFLICT (application_id, process_id) DO NOTHING;
$$;

-- Workflow states of the application (kind STATUS / STAGE); p_owners[i] = default owner team name or NULL
CREATE OR REPLACE FUNCTION pg_temp.wf_states(p_app text, p_kind text, p_codes text[], p_owners text[] DEFAULT '{}',
                                             p_initial text[] DEFAULT '{}', p_closed text[] DEFAULT '{}')
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO latam_v3.app_workflow_states (application_id, status_code, kind, is_initial, is_closed, default_owner_team_id, sort_order)
    SELECT a.id, st.code, p_kind, u.c = ANY (p_initial), u.c = ANY (p_closed),
           (SELECT t.id FROM latam_v3.app_teams t WHERE lower(t.name) = lower(p_owners[u.ord])), u.ord::integer * 10
    FROM unnest(p_codes) WITH ORDINALITY AS u (c, ord)
    JOIN latam_v3.app_statuses st ON lower(st.code) = lower(u.c)
    JOIN latam_v3.app_applications a ON a.code = p_app
    ON CONFLICT (application_id, kind, status_code) DO NOTHING;
$$;

-- Workflow roles: p_rows = array of [code, name, kind, team name, assignee source, precedence, inherits]
CREATE OR REPLACE FUNCTION pg_temp.wf_roles(p_app text, p_rows text[][])
RETURNS void
LANGUAGE sql
AS $$
    INSERT INTO latam_v3.app_workflow_roles (application_id, code, name, role_kind, team_id, assignee_source, precedence, inherits_owner_team_rules)
    SELECT a.id, p_rows[i][1], p_rows[i][2], p_rows[i][3],
           (SELECT t.id FROM latam_v3.app_teams t WHERE lower(t.name) = lower(nullif(p_rows[i][4], ''))),
           nullif(p_rows[i][5], ''), p_rows[i][6]::integer, coalesce(nullif(p_rows[i][7], '')::boolean, false)
    FROM generate_subscripts(p_rows, 1) AS i
    JOIN latam_v3.app_applications a ON a.code = p_app
    WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles r WHERE r.application_id = a.id AND lower(r.code) = lower(p_rows[i][1]));
$$;
