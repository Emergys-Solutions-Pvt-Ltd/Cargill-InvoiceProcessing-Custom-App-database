-- GENERATED from common/invoices/templates/tables/40_{{T}}.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.sjo_invoices - SJO invoices (Invoices grid, Create / Bulk upload, Invoice Details)
-- Every app has its own invoice table; invoice ids are unique per app.
-- Common core columns (identical in gpp / sjo / rospbu) + the SJO fields.
-- Depends on: latam_v3.app_modules, latam_v3.app_vendors, latam_v3.app_country_stations, latam_v3.app_statuses, latam_v3.app_processes,
--             latam_v3.app_cities, latam_v3.app_teams, latam_v3.app_auth_users, latam_v3.app_countries, latam_v3.app_business_units, latam_v3.sjo_erp_systems
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.sjo_invoices (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_sjo_invoices PRIMARY KEY,
    invoice_code                varchar(60)     NOT NULL CONSTRAINT uq_sjo_invoices_code UNIQUE,   -- public id, unique within SJO
    module_id                   uuid         NOT NULL CONSTRAINT fk_sjo_invoices_module  REFERENCES latam_v3.app_modules (id),
    vendor_id                   uuid         NULL     CONSTRAINT fk_sjo_invoices_vendor  REFERENCES latam_v3.app_vendors (id),
    station_id                  uuid         NULL     CONSTRAINT fk_sjo_invoices_station REFERENCES latam_v3.app_country_stations (id),
    invoice_1a                  varchar(30)     NULL,           -- "1a Invoice" column
    invoice_2a                  varchar(30)     NULL,           -- "2a Invoice" column
    first_invoice_number        varchar(20)     NULL,           -- 1° Invoice Number (point of sale)
    second_invoice_number       varchar(20)     NULL,           -- 2° Invoice Number
    invoice_date                date            NULL,
    expiry_days                 integer         NULL,
    invoice_expiry_date         timestamptz(0)  NULL,
    support_team                boolean         NOT NULL DEFAULT false,
    pre_settlement_number       varchar(30)     NULL,
    credit_note                 boolean         NOT NULL DEFAULT false,
    currency_code               char(3)         NOT NULL DEFAULT 'ARS',
    amount                      numeric(18,2)   NOT NULL CONSTRAINT ck_sjo_invoices_amount CHECK (amount >= 0),
    invoice_subtotal            numeric(18,2)   NULL,
    invoice_subtotal_with_tax   numeric(18,2)   NULL,
    status                      varchar(60)     NOT NULL DEFAULT 'Pending'
                                CONSTRAINT fk_sjo_invoices_status REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE,
    reception_date              date            NOT NULL,
    email_reception_date        timestamptz(0)  NULL,
    -- Workflow / Super User fields (Invoice Details page)
    process_id                  uuid         NULL CONSTRAINT fk_sjo_invoices_process          REFERENCES latam_v3.app_processes (id),
    origin_city_id              uuid         NULL CONSTRAINT fk_sjo_invoices_origin_city      REFERENCES latam_v3.app_cities (id),
    destination_city_id         uuid         NULL CONSTRAINT fk_sjo_invoices_destination_city REFERENCES latam_v3.app_cities (id),
    team_id                     uuid         NULL CONSTRAINT fk_sjo_invoices_team             REFERENCES latam_v3.app_teams (id),   -- owning team (GP Stage is the separate stage column)
    assigned_user_id            uuid         NULL CONSTRAINT fk_sjo_invoices_assigned_user    REFERENCES latam_v3.app_auth_users (id),
    claim_number                numeric(18,2)   NOT NULL DEFAULT 0 CONSTRAINT ck_sjo_invoices_claim_number CHECK (claim_number >= 0),
    additional_info             varchar(1000)   NULL,
    filenet_id                  varchar(60)     NULL,           -- document id in IBM FileNet

    -- SJO fields (formerly sjo.invoice_sjo_fields). NULL for invoices imported by SAP / OnBase until
    -- saved in Invoice Details; Create Invoice and Details "Save" require country, BU, ERP, ID Fiscal.
    country_id                  uuid         NULL CONSTRAINT fk_sjo_invoices_country REFERENCES latam_v3.app_countries (id),
    business_unit_id            uuid         NULL CONSTRAINT fk_sjo_invoices_bu      REFERENCES latam_v3.app_business_units (id),
    erp_system_id               uuid         NULL CONSTRAINT fk_sjo_invoices_erp     REFERENCES latam_v3.sjo_erp_systems (id),
    id_fiscal                   varchar(30)     NULL,           -- vendor tax id, e.g. 135266470
    ab_number                   varchar(30)     NULL,           -- JDE Address Book number, e.g. 39102783
    ab_name                     varchar(255)    NULL,           -- Address Book name, e.g. CITIBANK NA
    flow_turn_down              boolean         NOT NULL DEFAULT false,
    critical_vendor             boolean         NOT NULL DEFAULT false,
    urgent_invoice              boolean         NOT NULL DEFAULT false,

    created_by                  uuid         NULL CONSTRAINT fk_sjo_invoices_created_by REFERENCES latam_v3.app_auth_users (id),
    updated_by                  uuid         NULL CONSTRAINT fk_sjo_invoices_updated_by REFERENCES latam_v3.app_auth_users (id),
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT ck_sjo_invoices_id_fiscal CHECK (id_fiscal IS NULL OR btrim(id_fiscal) <> '')
);

CREATE INDEX IF NOT EXISTS ix_sjo_invoices_module_status   ON latam_v3.sjo_invoices (module_id, status) INCLUDE (reception_date, amount);
CREATE INDEX IF NOT EXISTS ix_sjo_invoices_module_received ON latam_v3.sjo_invoices (module_id, reception_date DESC);
CREATE INDEX IF NOT EXISTS ix_sjo_invoices_vendor          ON latam_v3.sjo_invoices (vendor_id);
CREATE INDEX IF NOT EXISTS ix_sjo_invoices_team            ON latam_v3.sjo_invoices (team_id);
CREATE INDEX IF NOT EXISTS ix_sjo_invoices_assigned_user   ON latam_v3.sjo_invoices (assigned_user_id);

CREATE INDEX IF NOT EXISTS ix_sjo_invoices_id_fiscal       ON latam_v3.sjo_invoices (id_fiscal);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- Phase 1 workflow engine (latam_v3.usp_invoice_transition): optimistic-lock version, every write adds 1
ALTER TABLE latam_v3.sjo_invoices ADD COLUMN IF NOT EXISTS row_version integer NOT NULL DEFAULT 1;

-- Fields of the Salesforce SJO invoice that had no column (report fields, H-PO-PD-007). Empty for existing rows.
-- Picklists are plain text; user lookups reference latam_v3.app_auth_users; the "of the fiscal id" ones are copies of the fiscal-id record's value.
ALTER TABLE latam_v3.sjo_invoices
    ADD COLUMN IF NOT EXISTS record_type varchar(100),   -- Tipo de registro
    ADD COLUMN IF NOT EXISTS po_number text,   -- PO Number
    ADD COLUMN IF NOT EXISTS of_number numeric(18,0),   -- N de OF
    ADD COLUMN IF NOT EXISTS cuit_due_date date,   -- CUIT Fecha de vencimiento de la fact
    ADD COLUMN IF NOT EXISTS numero_documento varchar(50),   -- N de documento
    ADD COLUMN IF NOT EXISTS general_comment varchar(1000),   -- General Comments
    ADD COLUMN IF NOT EXISTS bu_user_id uuid NULL CONSTRAINT fk_sjo_invoices_bu_user REFERENCES latam_v3.app_auth_users (id),   -- Usuario BU
    ADD COLUMN IF NOT EXISTS exception_comment text,
    ADD COLUMN IF NOT EXISTS exception_category varchar(100),   -- Categoria Excepcion
    ADD COLUMN IF NOT EXISTS pending_exception_comment text,
    ADD COLUMN IF NOT EXISTS onbase_folder varchar(255),   -- Carpeta de OnBase
    ADD COLUMN IF NOT EXISTS sub_process varchar(100),   -- Subproceso
    ADD COLUMN IF NOT EXISTS rejection_category varchar(100),   -- Categoria Rechazo
    ADD COLUMN IF NOT EXISTS payment_instrument_cuit varchar(255),   -- Inst Pago (of the fiscal id)
    ADD COLUMN IF NOT EXISTS coding_user_id uuid NULL CONSTRAINT fk_sjo_invoices_coding_user REFERENCES latam_v3.app_auth_users (id),   -- Specific User
    ADD COLUMN IF NOT EXISTS coding_completed boolean NOT NULL DEFAULT false,   -- Coding Completed
    ADD COLUMN IF NOT EXISTS reject_reason text,
    ADD COLUMN IF NOT EXISTS rfc_receptor varchar(255),   -- RFC Receptor
    ADD COLUMN IF NOT EXISTS client_email varchar(255),
    ADD COLUMN IF NOT EXISTS instruction varchar(100),   -- Instruction
    ADD COLUMN IF NOT EXISTS user_id uuid NULL CONSTRAINT fk_sjo_invoices_user REFERENCES latam_v3.app_auth_users (id),   -- User
    ADD COLUMN IF NOT EXISTS approver_id uuid NULL CONSTRAINT fk_sjo_invoices_approver REFERENCES latam_v3.app_auth_users (id),   -- Approver
    ADD COLUMN IF NOT EXISTS document_type varchar(100),   -- Tipo de documento
    ADD COLUMN IF NOT EXISTS folio varchar(255),   -- Folio
    ADD COLUMN IF NOT EXISTS approver_comments text,
    ADD COLUMN IF NOT EXISTS receiving_company varchar(255),   -- Empresa Receptora
    ADD COLUMN IF NOT EXISTS payment_form numeric(18,2),   -- Forma de Pago
    ADD COLUMN IF NOT EXISTS payment_method varchar(255),   -- Metodo de Pago
    ADD COLUMN IF NOT EXISTS status_ap varchar(255),   -- Status AP
    ADD COLUMN IF NOT EXISTS json_request_body text,   -- JSON Request Body
    ADD COLUMN IF NOT EXISTS of_approver_id uuid NULL CONSTRAINT fk_sjo_invoices_of_approver REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 1
    ADD COLUMN IF NOT EXISTS payment_term_cuit numeric(18,2),   -- Plazo de Pago (of the fiscal id)
    ADD COLUMN IF NOT EXISTS payment_term numeric(18,2),   -- Plazo de Pago
    ADD COLUMN IF NOT EXISTS po_completed boolean NOT NULL DEFAULT false,   -- PO Completed
    ADD COLUMN IF NOT EXISTS is_pending_exception boolean NOT NULL DEFAULT false,   -- is_pending_Exception
    ADD COLUMN IF NOT EXISTS payment_instrument varchar(255);   -- Inst De Pago

