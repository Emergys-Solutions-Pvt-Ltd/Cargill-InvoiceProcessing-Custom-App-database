-- =====================================================================
-- latam_v3.app_workflow_config_audit - every insert / update / delete on the workflow configuration tables
-- Written by trigger function latam_v3.ufn_workflow_config_audit; actor_user_id from SET LOCAL app.user_id.
-- Depends on: latam_v3.app_applications
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_config_audit (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_config_audit PRIMARY KEY,
    application_id  uuid            NULL CONSTRAINT fk_workflow_config_audit_application REFERENCES latam_v3.app_applications (id),
    table_name      varchar(63)     NOT NULL,
    row_id          uuid            NULL,
    action          char(1)         NOT NULL CONSTRAINT ck_workflow_config_audit_action CHECK (action IN ('I', 'U', 'D')),
    old_row         jsonb           NULL,
    new_row         jsonb           NULL,
    actor_user_id   uuid            NULL,       -- no FK: audit rows outlive users
    created_at      timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_workflow_config_audit_app ON latam_v3.app_workflow_config_audit (application_id, created_at DESC);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
