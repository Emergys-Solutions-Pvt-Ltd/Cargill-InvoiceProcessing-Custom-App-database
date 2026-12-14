-- =====================================================================
-- latam_v3.app_workflow_states - statuses (kind STATUS, stored in invoices.status) and GP stages (kind STAGE,
-- stored in gpp_invoices.stage) enabled per application. status_code points at the global
-- vocabulary latam_v3.app_statuses (code), ON UPDATE CASCADE like the invoice columns.
-- default_owner_team_id: team that normally holds an invoice in this status (reference data only).
-- Depends on: latam_v3.app_applications, latam_v3.app_statuses, latam_v3.app_teams, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_states (
    id                      uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_states PRIMARY KEY,
    application_id          uuid            NOT NULL CONSTRAINT fk_workflow_states_application REFERENCES latam_v3.app_applications (id),
    status_code             varchar(60)     NOT NULL CONSTRAINT fk_workflow_states_status REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE,
    kind                    varchar(10)     NOT NULL DEFAULT 'STATUS'
                            CONSTRAINT ck_workflow_states_kind CHECK (kind IN ('STATUS', 'STAGE')),
    is_initial              boolean         NOT NULL DEFAULT false,
    is_closed               boolean         NOT NULL DEFAULT false,
    default_owner_team_id   uuid            NULL CONSTRAINT fk_workflow_states_owner_team REFERENCES latam_v3.app_teams (id),
    color                   varchar(20)     NULL,       -- overrides latam_v3.app_statuses.color when set
    sort_order              integer         NOT NULL DEFAULT 0,
    is_active               boolean         NOT NULL DEFAULT true,
    created_at              timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at              timestamptz(0)  NOT NULL DEFAULT now(),
    created_by              uuid            NULL CONSTRAINT fk_workflow_states_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by              uuid            NULL CONSTRAINT fk_workflow_states_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    CONSTRAINT uq_workflow_states UNIQUE (application_id, kind, status_code)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
