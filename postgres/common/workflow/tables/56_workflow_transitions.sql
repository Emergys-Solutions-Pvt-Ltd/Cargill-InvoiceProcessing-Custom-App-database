-- =====================================================================
-- latam_v3.app_workflow_transitions - the status changes a role may make (one row = one offered option)
-- Conditions (NULL = any): from_state_id (current status), process_id (GP process / SJO-ROSPBU invoice
-- type, invoices.process_id), path (NORMAL / TURN_DOWN, from invoices.flow_turn_down), country_id
-- (invoices.country_id), owner_team_id (invoices.team_id must equal it).
-- Within the acting role, rows with a from_state_id beat rows without one (fallback lists).
-- Effects: to_state_id (status), to_stage_id (GP stage; NULL = unchanged), next_owner_team_id
-- (NULL = unchanged), requires_assignee_role_id (payload or latam_v3.app_invoice_assignees must name the user),
-- clears_assignee_role_ids, set_flags (jsonb of boolean invoice columns, e.g. {"vip_control_done": false}).
-- guard_codes: latam_v3.app_workflow_guards codes, all must pass. source_ref: BRD section / row the rule comes from.
-- Depends on: latam_v3.app_applications, latam_v3.app_workflow_states, latam_v3.app_processes, latam_v3.app_countries, latam_v3.app_teams, latam_v3.app_workflow_roles
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_transitions (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_transitions PRIMARY KEY,
    application_id              uuid            NOT NULL CONSTRAINT fk_workflow_transitions_application REFERENCES latam_v3.app_applications (id),
    actor_role_id               uuid            NOT NULL CONSTRAINT fk_workflow_transitions_actor_role REFERENCES latam_v3.app_workflow_roles (id),
    from_state_id               uuid            NULL CONSTRAINT fk_workflow_transitions_from_state REFERENCES latam_v3.app_workflow_states (id),
    process_id                  uuid            NULL CONSTRAINT fk_workflow_transitions_process REFERENCES latam_v3.app_processes (id),
    path                        varchar(10)     NULL CONSTRAINT ck_workflow_transitions_path CHECK (path IN ('NORMAL', 'TURN_DOWN')),
    country_id                  uuid            NULL CONSTRAINT fk_workflow_transitions_country REFERENCES latam_v3.app_countries (id),
    owner_team_id               uuid            NULL CONSTRAINT fk_workflow_transitions_owner_team REFERENCES latam_v3.app_teams (id),
    action_kind                 varchar(20)     NOT NULL DEFAULT 'STATUS_CHANGE'
                                CONSTRAINT ck_workflow_transitions_action CHECK (action_kind IN ('STATUS_CHANGE', 'APPROVE', 'REJECT', 'RETURN', 'PREVIOUS_TEAM', 'SYSTEM')),
    to_state_id                 uuid            NOT NULL CONSTRAINT fk_workflow_transitions_to_state REFERENCES latam_v3.app_workflow_states (id),
    to_stage_id                 uuid            NULL CONSTRAINT fk_workflow_transitions_to_stage REFERENCES latam_v3.app_workflow_states (id),
    guard_codes                 text[]          NOT NULL DEFAULT '{}',
    next_owner_team_id          uuid            NULL CONSTRAINT fk_workflow_transitions_next_team REFERENCES latam_v3.app_teams (id),
    requires_assignee_role_id   uuid            NULL CONSTRAINT fk_workflow_transitions_assignee_role REFERENCES latam_v3.app_workflow_roles (id),
    clears_assignee_role_ids    uuid[]          NOT NULL DEFAULT '{}',
    set_flags                   jsonb           NOT NULL DEFAULT '{}'::jsonb,
    sort_order                  integer         NOT NULL DEFAULT 0,
    source_ref                  varchar(100)    NULL,
    notes                       varchar(500)    NULL,
    is_active                   boolean         NOT NULL DEFAULT true,
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    created_by                  uuid            NULL CONSTRAINT fk_workflow_transitions_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by                  uuid            NULL CONSTRAINT fk_workflow_transitions_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    CONSTRAINT ck_workflow_transitions_flags CHECK (jsonb_typeof(set_flags) = 'object')
);

-- One rule per combination (NULL conditions compared as equal; PostgreSQL 14 has no NULLS NOT DISTINCT)
CREATE UNIQUE INDEX IF NOT EXISTS uq_workflow_transitions_rule ON latam_v3.app_workflow_transitions (
    application_id, actor_role_id,
    coalesce(from_state_id, '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(process_id,    '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(path, ''),
    coalesce(country_id,    '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(owner_team_id, '00000000-0000-0000-0000-000000000000'::uuid),
    action_kind, to_state_id,
    coalesce(next_owner_team_id, '00000000-0000-0000-0000-000000000000'::uuid));
CREATE INDEX IF NOT EXISTS ix_workflow_transitions_lookup ON latam_v3.app_workflow_transitions (application_id, actor_role_id, from_state_id) WHERE is_active;

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- 2026-12-11 (H-OR-DB-003, decided by the user): the one data-driven exception to "closed statuses are final".
-- A rule with reopens_closed = true may start from a closed status (ROSPBU Super User: Rejected / Completed -> Pending VIP).
ALTER TABLE latam_v3.app_workflow_transitions ADD COLUMN IF NOT EXISTS reopens_closed boolean NOT NULL DEFAULT false;
