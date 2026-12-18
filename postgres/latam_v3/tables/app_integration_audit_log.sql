-- =====================================================================
-- latam_v3.app_integration_audit_log - who changed or triggered what on an integration
-- action: created | updated | deleted | secret_rotated | connection_tested | sync_requested |
--         job_retried | job_cancelled | cursor_reset
-- details lists changed field names and outcomes, never values of secrets.
-- Rows survive the integration (integration_id is cleared, details keep its name).
-- Depends on: latam_v3.app_integrations, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_integration_audit_log (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_integration_audit_log PRIMARY KEY,
    integration_id  uuid         NULL CONSTRAINT fk_integration_audit_integration REFERENCES latam_v3.app_integrations (id) ON DELETE SET NULL,
    actor_user_id   uuid         NULL CONSTRAINT fk_integration_audit_actor REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    action          varchar(30)     NOT NULL,
    details         jsonb           NULL,
    created_at      timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_integration_audit_integration ON latam_v3.app_integration_audit_log (integration_id, created_at DESC);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
