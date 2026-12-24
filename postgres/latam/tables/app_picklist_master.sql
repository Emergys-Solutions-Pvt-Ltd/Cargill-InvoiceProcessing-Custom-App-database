-- =====================================================================
-- latam.app_picklist_master - one row per picklist (a Salesforce field with a fixed list of values),
-- per application. Brought back from LATAM_V2.picklist_master (lost in the latam_v3 move).
-- The values live in latam.app_picklist_value_master. Idempotent: creates the table when missing;
-- the UPGRADES section brings existing databases up to date. Run through deploy_schema.sql.
--
-- How a picklist is tied to an invoice column: by TEXT, not by foreign key.
--   sf_source_object_name + sf_source_field_api_name   e.g. 'GP-Invoice' + 'BMCRF_Status__c'
-- The invoice tables keep the plain value text.
-- value_source_type:
--   ADMIN_MANAGED_PICKLIST  the values are rows of app_picklist_value_master
--   LOOKUP_MASTER           the values come from another master; domain_code names it
--                           (COUNTRY, BUSINESS_UNIT, ERP, CURRENCY); no value rows
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.app_picklist_master (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_picklist_master PRIMARY KEY,
    application_id              uuid            NOT NULL
                                    CONSTRAINT fk_picklist_master_application REFERENCES latam.app_applications (id)
                                    ON UPDATE RESTRICT ON DELETE RESTRICT,
    sf_source_object_name       varchar(255)    NOT NULL,           -- e.g. GP-Invoice, SJO-Configuration-Data
    sf_source_field_api_name    varchar(255)    NOT NULL,           -- e.g. BMCRF_Status__c
    sf_field_label              varchar(255)    NOT NULL,
    value_source_type           varchar(40)     NOT NULL
                                    CONSTRAINT ck_picklist_master_source_type
                                    CHECK (value_source_type IN ('ADMIN_MANAGED_PICKLIST', 'LOOKUP_MASTER')),
    domain_code                 varchar(100)    NULL,               -- LOOKUP_MASTER only: COUNTRY / BUSINESS_UNIT / ERP / CURRENCY
    is_active                   boolean         NOT NULL DEFAULT true,
    source_basis                varchar(100)    NOT NULL,           -- e.g. SOURCE_METADATA
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT uq_picklist_master_source_field UNIQUE (application_id, sf_source_object_name, sf_source_field_api_name)
);

CREATE INDEX IF NOT EXISTS ix_picklist_master_application ON latam.app_picklist_master (application_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
