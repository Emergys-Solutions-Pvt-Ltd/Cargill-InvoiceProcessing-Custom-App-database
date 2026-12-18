-- =====================================================================
-- latam_v3.app_field_access_fields - field catalog per application x screen (H-OR-DB-006): every field the screen can show, so
-- latam_v3.usp_field_access_get returns all of them (rule access or the screen default) and the UI needs no list of its own.
-- ui_field_id = the frontend field id (e.g. gpInvoiceFields.js); field_key = the rule key (invoice column name, or a name for
-- fields with no column such as cuit / is_manual). Several UI fields may share a field_key.
-- Depends on: latam_v3.app_applications
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_field_access_fields (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_field_access_fields PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_field_access_fields_application REFERENCES latam_v3.app_applications (id),
    screen          varchar(50)     NOT NULL,
    ui_field_id     varchar(100)    NOT NULL,
    field_key       varchar(100)    NOT NULL,
    label           varchar(200)    NULL,
    sort_order      integer         NOT NULL DEFAULT 0,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_field_access_fields ON latam_v3.app_field_access_fields (application_id, lower(screen), ui_field_id);
CREATE INDEX IF NOT EXISTS ix_field_access_fields_key ON latam_v3.app_field_access_fields (application_id, lower(screen), lower(field_key));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
