-- =====================================================================
-- app.workflow_states - statuses (kind STATUS, stored in invoices.status) and GP stages (kind STAGE,
-- stored in gpp_invoices.stage) enabled per application. status_code points at the global
-- vocabulary app.statuses (code), ON UPDATE CASCADE like the invoice columns.
-- default_owner_team_id: team that normally holds an invoice in this status (reference data only).
-- Depends on: app.applications, app.statuses, app.teams, app_auth.users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS app.workflow_states (
    id                      uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_states PRIMARY KEY,
    application_id          uuid            NOT NULL CONSTRAINT fk_workflow_states_application REFERENCES app.applications (id),
    status_code             varchar(60)     NOT NULL CONSTRAINT fk_workflow_states_status REFERENCES app.statuses (code) ON UPDATE CASCADE,
    kind                    varchar(10)     NOT NULL DEFAULT 'STATUS'
                            CONSTRAINT ck_workflow_states_kind CHECK (kind IN ('STATUS', 'STAGE')),
    is_initial              boolean         NOT NULL DEFAULT false,
    is_closed               boolean         NOT NULL DEFAULT false,
    default_owner_team_id   uuid            NULL CONSTRAINT fk_workflow_states_owner_team REFERENCES app.teams (id),
    color                   varchar(20)     NULL,       -- overrides app.statuses.color when set
    sort_order              integer         NOT NULL DEFAULT 0,
    is_active               boolean         NOT NULL DEFAULT true,
    created_at              timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at              timestamptz(0)  NOT NULL DEFAULT now(),
    created_by              uuid            NULL CONSTRAINT fk_workflow_states_created_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    updated_by              uuid            NULL CONSTRAINT fk_workflow_states_updated_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    CONSTRAINT uq_workflow_states UNIQUE (application_id, kind, status_code)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
