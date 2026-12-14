-- =====================================================================
-- latam_v3.app_field_access_screens - default access per application x screen for fields no rule matches (H-OR-DB-006)
-- No row = READ_ONLY (the phase-1 behaviour). GP invoice_details = HIDDEN: a team user sees only what its Salesforce block drew.
-- Read by latam_v3.usp_field_access_get. The app role Admin is not handled here (the API lets Admin pass).
-- Depends on: latam_v3.app_applications
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_field_access_screens (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_field_access_screens PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_field_access_screens_application REFERENCES latam_v3.app_applications (id),
    screen          varchar(50)     NOT NULL,
    default_access  varchar(10)     NOT NULL
                    CONSTRAINT ck_field_access_screens_default CHECK (default_access IN ('READ_ONLY', 'HIDDEN')),
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_field_access_screens ON latam_v3.app_field_access_screens (application_id, lower(screen));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
