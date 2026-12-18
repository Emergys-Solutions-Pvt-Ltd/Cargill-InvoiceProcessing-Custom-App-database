-- =====================================================================
-- latam_v3.app_invoice_status_history - one row per status move made through latam_v3.usp_invoice_transition
-- Insert-only. invoice_id points at the application's invoice table (no FK: three invoice tables),
-- so history outlives a deleted invoice. actor_user_id matches SET LOCAL app.user_id.
-- Depends on: latam_v3.app_applications, latam_v3.app_workflow_transitions, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_invoice_status_history (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_invoice_status_history PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_invoice_status_history_application REFERENCES latam_v3.app_applications (id),
    invoice_id      uuid            NOT NULL,
    invoice_code    varchar(60)     NOT NULL,
    from_status     varchar(60)     NULL,
    to_status       varchar(60)     NOT NULL,
    from_stage      varchar(60)     NULL,
    to_stage        varchar(60)     NULL,
    from_team_id    uuid            NULL,
    to_team_id      uuid            NULL,
    transition_id   uuid            NULL CONSTRAINT fk_invoice_status_history_transition REFERENCES latam_v3.app_workflow_transitions (id) ON DELETE SET NULL,
    action_kind     varchar(20)     NULL,
    acting_role     varchar(40)     NULL,
    actor_user_id   uuid            NULL CONSTRAINT fk_invoice_status_history_actor REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    comment         varchar(2000)   NULL,
    payload         jsonb           NULL,
    created_at      timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_invoice_status_history_invoice ON latam_v3.app_invoice_status_history (application_id, invoice_id, created_at);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
