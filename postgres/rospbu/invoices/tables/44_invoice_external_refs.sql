-- GENERATED from common/invoices/templates/tables/44_invoice_external_refs.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.rospbu_invoice_external_refs - where an imported ROSPBU invoice came from (traceability + de-duplication)
-- (source_system, external_key) is unique within ROSPBU, so a source document produces one ROSPBU
-- invoice whichever integration, profile or job imports it. payload_hash detects changes so
-- unchanged records are skipped on re-sync. Never purged: links the invoice to its source,
-- profile and the first / last job that touched it.
-- Depends on: latam_v3.rospbu_invoices, latam_v3.app_integrations, latam_v3.app_integration_profiles, latam_v3.app_integration_sync_jobs
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.rospbu_invoice_external_refs (
    id                  uuid DEFAULT gen_random_uuid() CONSTRAINT pk_rospbu_external_refs PRIMARY KEY,
    invoice_id          uuid         NOT NULL CONSTRAINT fk_rospbu_external_refs_invoice REFERENCES latam_v3.rospbu_invoices (id) ON DELETE CASCADE,
    source_system       varchar(100)    NOT NULL,
    external_key        varchar(200)    NOT NULL,                   -- e.g. '1010/2026/5105600123'
    integration_id      uuid         NULL CONSTRAINT fk_rospbu_external_refs_integration REFERENCES latam_v3.app_integrations (id) ON DELETE SET NULL,
    profile_id          uuid         NULL CONSTRAINT fk_rospbu_external_refs_profile REFERENCES latam_v3.app_integration_profiles (id) ON DELETE SET NULL,
    external_doc        jsonb           NULL,                       -- key fields by name, e.g. {"CompanyCode": "1010", ...}
    source_changed_at   timestamptz(3)  NULL,
    payload_hash        char(64)        NOT NULL,                   -- sha256 of the mapped invoice
    source_state        varchar(20)     NOT NULL DEFAULT 'active',  -- active | cancelled
    first_job_id        uuid         NULL CONSTRAINT fk_rospbu_external_refs_first_job REFERENCES latam_v3.app_integration_sync_jobs (id) ON DELETE SET NULL,
    last_job_id         uuid         NULL CONSTRAINT fk_rospbu_external_refs_last_job REFERENCES latam_v3.app_integration_sync_jobs (id) ON DELETE SET NULL,
    first_synced_at     timestamptz(0)  NOT NULL DEFAULT now(),
    last_synced_at      timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT ck_rospbu_external_refs_state CHECK (source_state IN ('active', 'cancelled'))
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_rospbu_external_refs_source_key ON latam_v3.rospbu_invoice_external_refs (source_system, external_key);
CREATE UNIQUE INDEX IF NOT EXISTS ux_rospbu_external_refs_invoice ON latam_v3.rospbu_invoice_external_refs (invoice_id);
CREATE INDEX IF NOT EXISTS ix_rospbu_external_refs_integration ON latam_v3.rospbu_invoice_external_refs (integration_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
