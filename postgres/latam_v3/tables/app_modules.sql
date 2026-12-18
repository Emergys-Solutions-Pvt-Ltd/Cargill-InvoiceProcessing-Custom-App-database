-- =====================================================================
-- latam_v3.app_modules - UI route slugs (/app/:appId) mapped to their parent application
-- e.g. gp-tool, freight-processing -> GP ; sjo-index-processing -> sjo
-- Depends on: latam_v3.app_applications
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_modules (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_app_modules PRIMARY KEY,
    application_id  uuid         NOT NULL CONSTRAINT fk_app_modules_app REFERENCES latam_v3.app_applications (id),
    slug            varchar(100)    NOT NULL CONSTRAINT uq_app_modules_slug UNIQUE,
    name            varchar(150)    NOT NULL,
    invoice_prefix  varchar(30)     NOT NULL,                       -- used for INV-<PREFIX>-nnnn ids
    is_active       boolean         NOT NULL DEFAULT true
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
