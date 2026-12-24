-- =====================================================================
-- latam.app_picklist_value_master - the values of an ADMIN_MANAGED_PICKLIST (latam.app_picklist_master).
-- Brought back from LATAM_V2.picklist_value_master (lost in the latam_v3 move).
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- Run through deploy_schema.sql.
--
-- Deleting a picklist deletes its values (ON DELETE CASCADE). Deleting an application is refused while
-- picklists or values exist. value_code is NOT unique on purpose: the Salesforce data repeats a code inside
-- one picklist (GP Invoice Type has 'Controlador Fiscal' twice); display_order is what is unique.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.app_picklist_value_master (
    id                  uuid DEFAULT gen_random_uuid() CONSTRAINT pk_picklist_value_master PRIMARY KEY,
    application_id      uuid            NOT NULL
                            CONSTRAINT fk_picklist_value_master_application REFERENCES latam.app_applications (id)
                            ON UPDATE RESTRICT ON DELETE RESTRICT,
    picklist_id         uuid            NOT NULL
                            CONSTRAINT fk_picklist_value_master_picklist REFERENCES latam.app_picklist_master (id)
                            ON UPDATE RESTRICT ON DELETE CASCADE,
    value_code          varchar(255)    NOT NULL,
    value_label         varchar(255)    NOT NULL,
    display_order       integer         NULL,
    is_active           boolean         NOT NULL DEFAULT true,
    is_admin_added      boolean         NOT NULL DEFAULT false,     -- true = added in the app, false = came from Salesforce
    source_basis        varchar(100)    NOT NULL,                   -- e.g. SOURCE_METADATA, ADMIN_ADDED
    created_at          timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at          timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT uq_picklist_value_master_order UNIQUE (picklist_id, display_order)
);

CREATE INDEX IF NOT EXISTS ix_picklist_value_master_picklist ON latam.app_picklist_value_master (picklist_id);
CREATE INDEX IF NOT EXISTS ix_picklist_value_master_application ON latam.app_picklist_value_master (application_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
