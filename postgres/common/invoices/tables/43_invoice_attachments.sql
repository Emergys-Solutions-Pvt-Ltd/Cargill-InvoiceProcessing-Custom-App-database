-- =====================================================================
-- latam_v3.invoice_attachments - invoice PDFs and supporting documents of ALL apps (GPP, SJO, ROSPBU) in one table
-- app_code says which app's invoice the row belongs to ('gpp' | 'sjo' | 'rospbu', the same keys as
-- app_applications.db_schema and app_invoice_audit_log.app_schema). invoice_id points at latam_v3.<app>_invoices(id);
-- source_email_id at latam_v3.<app>_invoice_source_emails(id). There is NO foreign key to either (three different
-- target tables): the usp_<app>_attachment_add procedure checks that the invoice exists in the app's table.
-- Rows are never left behind by the application: it has no invoice delete; a future delete must remove these rows.
-- Depends on: nothing (no FKs)
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.invoice_attachments (
    id                  uuid DEFAULT gen_random_uuid() CONSTRAINT pk_attachments PRIMARY KEY,
    app_code            varchar(20)     NOT NULL CONSTRAINT ck_attachments_app_code CHECK (app_code IN ('gpp', 'sjo', 'rospbu')),
    invoice_id          uuid            NOT NULL,
    file_name           varchar(255)    NOT NULL,
    title               varchar(255)    NULL,
    category            varchar(50)     NOT NULL,                   -- Invoice Document, Tax Document, Manifest
    mime_type           varchar(100)    NOT NULL DEFAULT 'application/pdf',
    size_bytes          bigint          NULL,
    storage_path        varchar(500)    NOT NULL,
    is_primary          boolean         NOT NULL DEFAULT false,
    uploaded_at         timestamptz(0)  NOT NULL DEFAULT now(),
    -- Attachments that arrived with the source email (NULL = uploaded by a user)
    source_email_id     uuid            NULL,
    storage_provider    varchar(20)     NOT NULL DEFAULT 'local',
    storage_bucket      varchar(255)    NULL,
    content_sha256      char(64)        NULL,
    storage_etag        varchar(200)    NULL,
    CONSTRAINT ck_attachments_provider
        CHECK (storage_provider IN ('local', 's3') AND (storage_provider = 'local' OR storage_bucket IS NOT NULL))
);

CREATE INDEX IF NOT EXISTS ix_attachments_invoice ON latam_v3.invoice_attachments (app_code, invoice_id);
-- At most one primary PDF per invoice
CREATE UNIQUE INDEX IF NOT EXISTS ux_attachments_primary ON latam_v3.invoice_attachments (app_code, invoice_id) WHERE is_primary;
-- One attachment row per S3 object (across all apps)
CREATE UNIQUE INDEX IF NOT EXISTS ux_attachments_s3_object
    ON latam_v3.invoice_attachments (storage_bucket, storage_path) WHERE storage_provider = 's3';
-- Migration of local files to S3 pages through local rows
CREATE INDEX IF NOT EXISTS ix_attachments_provider ON latam_v3.invoice_attachments (storage_provider, id);
CREATE INDEX IF NOT EXISTS ix_attachments_source_email ON latam_v3.invoice_attachments (source_email_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
