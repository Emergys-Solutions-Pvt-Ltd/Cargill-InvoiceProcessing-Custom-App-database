-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.gp_invoice_app - app companion of the Salesforce sheet table latam.gp_invoice (one row per invoice, keyed by the
-- Salesforce Id). Holds what the app needs and Salesforce does not have: the app invoice id (uuid; the API, attachments, audit,
-- status history and assignees use it), row_version, module, team / assignee / created_by / updated_by as app users, the source
-- e-mail and the external (ERP) reference. User decisions 2026-12-22 (H-OR-DB-013): companion option (b), no extra columns on the
-- sheet table, filled by the sheet table's AFTER INSERT trigger (latam.ufn_invoice_companion_fill) and by
-- latam.ufn_invoice_companion_backfill() for rows loaded before. Read through latam.vw_gpp_invoices.
-- Depends on: latam.gp_invoice, app_modules, app_teams, app_auth_users, app_mailbox_emails, app_cities, app_processes
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.gp_invoice_app (
    sf_id                text            CONSTRAINT pk_gp_invoice_app PRIMARY KEY
                                         CONSTRAINT fk_gp_invoice_app_invoice REFERENCES latam.gp_invoice (id) ON DELETE CASCADE ON UPDATE CASCADE,
    id                   uuid            NOT NULL DEFAULT gen_random_uuid() CONSTRAINT uq_gp_invoice_app_id UNIQUE,
    module_id            uuid            NULL CONSTRAINT fk_gp_invoice_app_module REFERENCES latam.app_modules (id),
    row_version          integer         NOT NULL DEFAULT 1,
    team_id              uuid            NULL CONSTRAINT fk_gp_invoice_app_team REFERENCES latam.app_teams (id) ON DELETE SET NULL,
    stage                varchar(60)     NULL,                    -- GP workflow stage (from BMCRF_GP_Stage__c on load)
    assigned_user_id     uuid            NULL CONSTRAINT fk_gp_invoice_app_assigned_user REFERENCES latam.app_auth_users (id) ON DELETE SET NULL,
    created_by           uuid            NULL CONSTRAINT fk_gp_invoice_app_created_by REFERENCES latam.app_auth_users (id) ON DELETE SET NULL,
    updated_by           uuid            NULL CONSTRAINT fk_gp_invoice_app_updated_by REFERENCES latam.app_auth_users (id) ON DELETE SET NULL,
    source_email_id      uuid            NULL CONSTRAINT fk_gp_invoice_app_source_email REFERENCES latam.app_mailbox_emails (id) ON DELETE SET NULL,
    -- external (ERP) reference, was latam.gpp_invoice_external_refs (one per invoice)
    ext_source_system    varchar(100)    NULL,
    ext_external_key     varchar(200)    NULL,
    ext_integration_id   uuid            NULL,
    ext_profile_id       uuid            NULL,
    ext_external_doc     jsonb           NULL,
    ext_source_changed_at timestamptz(3) NULL,
    ext_payload_hash     char(64)        NULL,
    ext_source_state     varchar(20)     NULL,
    ext_first_job_id     uuid            NULL,
    ext_last_job_id      uuid            NULL,
    ext_first_synced_at  timestamptz(0)  NULL,
    ext_last_synced_at   timestamptz(0)  NULL,
    created_at           timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at           timestamptz(0)  NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_gp_invoice_app_external ON latam.gp_invoice_app (ext_source_system, ext_external_key) WHERE ext_external_key IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_gp_invoice_app_team ON latam.gp_invoice_app (team_id);
CREATE INDEX IF NOT EXISTS ix_gp_invoice_app_assigned_user ON latam.gp_invoice_app (assigned_user_id);
-- lookups by invoice code (Salesforce Name) on the sheet table
CREATE INDEX IF NOT EXISTS ix_gp_invoice_name ON latam.gp_invoice (name);
-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
