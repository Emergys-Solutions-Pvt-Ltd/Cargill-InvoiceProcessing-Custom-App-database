-- GENERATED from common/invoices/templates/tables/40_{{T}}.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.rospbu_invoices - ROSPBU invoices (Invoices grid, Create / Bulk upload, Invoice Details)
-- Every app has its own invoice table; invoice ids are unique per app.
-- Common core columns (identical in gpp / sjo / rospbu) + the ROSPBU fields.
-- Depends on: latam_v3.app_modules, latam_v3.app_vendors, latam_v3.app_country_stations, latam_v3.app_statuses, latam_v3.app_processes,
--             latam_v3.app_cities, latam_v3.app_teams, latam_v3.app_auth_users, latam_v3.app_countries, latam_v3.app_business_units, latam_v3.sjo_erp_systems
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.rospbu_invoices (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_rospbu_invoices PRIMARY KEY,
    invoice_code                varchar(60)     NOT NULL CONSTRAINT uq_rospbu_invoices_code UNIQUE,   -- public id, unique within ROSPBU
    module_id                   uuid         NOT NULL CONSTRAINT fk_rospbu_invoices_module  REFERENCES latam_v3.app_modules (id),
    vendor_id                   uuid         NULL     CONSTRAINT fk_rospbu_invoices_vendor  REFERENCES latam_v3.app_vendors (id),
    station_id                  uuid         NULL     CONSTRAINT fk_rospbu_invoices_station REFERENCES latam_v3.app_country_stations (id),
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
    amount                      numeric(18,2)   NOT NULL CONSTRAINT ck_rospbu_invoices_amount CHECK (amount >= 0),
    invoice_subtotal            numeric(18,2)   NULL,
    invoice_subtotal_with_tax   numeric(18,2)   NULL,
    status                      varchar(60)     NOT NULL DEFAULT 'Pending'
                                CONSTRAINT fk_rospbu_invoices_status REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE,
    reception_date              date            NOT NULL,
    email_reception_date        timestamptz(0)  NULL,
    -- Workflow / Super User fields (Invoice Details page)
    process_id                  uuid         NULL CONSTRAINT fk_rospbu_invoices_process          REFERENCES latam_v3.app_processes (id),
    origin_city_id              uuid         NULL CONSTRAINT fk_rospbu_invoices_origin_city      REFERENCES latam_v3.app_cities (id),
    destination_city_id         uuid         NULL CONSTRAINT fk_rospbu_invoices_destination_city REFERENCES latam_v3.app_cities (id),
    team_id                     uuid         NULL CONSTRAINT fk_rospbu_invoices_team             REFERENCES latam_v3.app_teams (id),   -- owning team (GP Stage is the separate stage column)
    assigned_user_id            uuid         NULL CONSTRAINT fk_rospbu_invoices_assigned_user    REFERENCES latam_v3.app_auth_users (id),
    claim_number                numeric(18,2)   NOT NULL DEFAULT 0 CONSTRAINT ck_rospbu_invoices_claim_number CHECK (claim_number >= 0),
    additional_info             varchar(1000)   NULL,
    filenet_id                  varchar(60)     NULL,           -- document id in IBM FileNet

    -- ROSPBU fields ("ROSPBU Invoice Edit" page). Total de la FC = amount, Fecha de Fc = invoice_date,
    -- Moneda de la Fc = currency_code, Adicional Info = additional_info (common columns). All optional.
    country_id                  uuid         NULL CONSTRAINT fk_rospbu_invoices_country REFERENCES latam_v3.app_countries (id),        -- Pais
    business_unit_id            uuid         NULL CONSTRAINT fk_rospbu_invoices_bu      REFERENCES latam_v3.app_business_units (id),   -- BU
    erp_system_id               uuid         NULL CONSTRAINT fk_rospbu_invoices_erp     REFERENCES latam_v3.sjo_erp_systems (id),      -- ERP
    retencion                   varchar(50)     NOT NULL DEFAULT 'No aplica',
    codigo_imputacion           varchar(255)    NULL,
    nro_ar                      varchar(50)     NULL,
    cantidad                    numeric(18,2)   NULL,
    producto                    varchar(255)    NULL,
    np                          varchar(4000)   NULL,
    nro_remito                  varchar(50)     NULL,           -- N de remito
    filial                      varchar(100)    NULL,
    numero_documento            varchar(50)     NULL,
    general_comment             varchar(1000)   NULL,
    centro_emisor               varchar(20)     NULL,
    due_date                    date            NULL,           -- Fecha de Vencimiento
    po_number                   varchar(50)     NULL,           -- N de OC
    instrumento_pago            varchar(100)    NULL,
    timbrado                    varchar(50)     NULL,
    bp_number                   varchar(50)     NULL,
    numero_liquidacion          varchar(50)     NULL,
    branch_plant                varchar(100)    NULL,
    tipo_operacion              varchar(100)    NULL,           -- G_TIPO_OPER

    created_by                  uuid         NULL CONSTRAINT fk_rospbu_invoices_created_by REFERENCES latam_v3.app_auth_users (id),
    updated_by                  uuid         NULL CONSTRAINT fk_rospbu_invoices_updated_by REFERENCES latam_v3.app_auth_users (id),
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_rospbu_invoices_module_status   ON latam_v3.rospbu_invoices (module_id, status) INCLUDE (reception_date, amount);
CREATE INDEX IF NOT EXISTS ix_rospbu_invoices_module_received ON latam_v3.rospbu_invoices (module_id, reception_date DESC);
CREATE INDEX IF NOT EXISTS ix_rospbu_invoices_vendor          ON latam_v3.rospbu_invoices (vendor_id);
CREATE INDEX IF NOT EXISTS ix_rospbu_invoices_team            ON latam_v3.rospbu_invoices (team_id);
CREATE INDEX IF NOT EXISTS ix_rospbu_invoices_assigned_user   ON latam_v3.rospbu_invoices (assigned_user_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- ROSPBU fields (databases created before they existed)
ALTER TABLE latam_v3.rospbu_invoices
    ADD COLUMN IF NOT EXISTS country_id uuid NULL CONSTRAINT fk_rospbu_invoices_country REFERENCES latam_v3.app_countries (id),
    ADD COLUMN IF NOT EXISTS business_unit_id uuid NULL CONSTRAINT fk_rospbu_invoices_bu REFERENCES latam_v3.app_business_units (id),
    ADD COLUMN IF NOT EXISTS erp_system_id uuid NULL CONSTRAINT fk_rospbu_invoices_erp REFERENCES latam_v3.sjo_erp_systems (id),
    ADD COLUMN IF NOT EXISTS retencion varchar(50) NOT NULL DEFAULT 'No aplica',
    ADD COLUMN IF NOT EXISTS codigo_imputacion varchar(255) NULL,
    ADD COLUMN IF NOT EXISTS nro_ar varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS cantidad numeric(18,2) NULL,
    ADD COLUMN IF NOT EXISTS producto varchar(255) NULL,
    ADD COLUMN IF NOT EXISTS np varchar(4000) NULL,
    ADD COLUMN IF NOT EXISTS nro_remito varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS filial varchar(100) NULL,
    ADD COLUMN IF NOT EXISTS numero_documento varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS general_comment varchar(1000) NULL,
    ADD COLUMN IF NOT EXISTS centro_emisor varchar(20) NULL,
    ADD COLUMN IF NOT EXISTS due_date date NULL,
    ADD COLUMN IF NOT EXISTS po_number varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS instrumento_pago varchar(100) NULL,
    ADD COLUMN IF NOT EXISTS timbrado varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS bp_number varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS numero_liquidacion varchar(50) NULL,
    ADD COLUMN IF NOT EXISTS branch_plant varchar(100) NULL,
    ADD COLUMN IF NOT EXISTS tipo_operacion varchar(100) NULL;

-- Phase 1 workflow engine (latam_v3.usp_invoice_transition): optimistic-lock version, every write adds 1
ALTER TABLE latam_v3.rospbu_invoices ADD COLUMN IF NOT EXISTS row_version integer NOT NULL DEFAULT 1;

-- Fields of the Salesforce ROSPBU invoice that had no column (report fields, shared/handoffs H-PO-PD-005).
-- Empty for existing rows. Picklists are plain text like retencion / tipo_operacion; user lookups reference latam_v3.app_auth_users.
ALTER TABLE latam_v3.rospbu_invoices
    ADD COLUMN IF NOT EXISTS urgent boolean NOT NULL DEFAULT false,                 -- Urgente
    ADD COLUMN IF NOT EXISTS is_exception boolean NOT NULL DEFAULT false,           -- isException
    ADD COLUMN IF NOT EXISTS is_pending_exception boolean NOT NULL DEFAULT false,   -- is_pending_Exception
    ADD COLUMN IF NOT EXISTS contains_vat boolean NOT NULL DEFAULT false,           -- Contiene IVA
    ADD COLUMN IF NOT EXISTS advance_payment boolean NOT NULL DEFAULT false,        -- Anticipo
    ADD COLUMN IF NOT EXISTS coding_user_id uuid NULL CONSTRAINT fk_rospbu_invoices_coding_user REFERENCES latam_v3.app_auth_users (id),   -- Specific User
    ADD COLUMN IF NOT EXISTS bu_user_id uuid NULL CONSTRAINT fk_rospbu_invoices_bu_user REFERENCES latam_v3.app_auth_users (id),           -- Usuario BU
    ADD COLUMN IF NOT EXISTS user_id uuid NULL CONSTRAINT fk_rospbu_invoices_user REFERENCES latam_v3.app_auth_users (id),                 -- User
    ADD COLUMN IF NOT EXISTS approver_id uuid NULL CONSTRAINT fk_rospbu_invoices_approver REFERENCES latam_v3.app_auth_users (id),         -- Approver
    ADD COLUMN IF NOT EXISTS ab_number varchar(255) NULL,            -- A/B Number
    ADD COLUMN IF NOT EXISTS cuit_ab_number varchar(255) NULL,       -- CUIT AB Number
    ADD COLUMN IF NOT EXISTS client_email varchar(255) NULL,
    ADD COLUMN IF NOT EXISTS email_subject varchar(255) NULL,
    ADD COLUMN IF NOT EXISTS receiving_company varchar(255) NULL,    -- Empresa Receptora
    ADD COLUMN IF NOT EXISTS service_request_id varchar(255) NULL,   -- ID solicitud de servicio
    ADD COLUMN IF NOT EXISTS accounting_account varchar(255) NULL,   -- BMCRF Cuenta contable
    ADD COLUMN IF NOT EXISTS authorization_code varchar(255) NULL,   -- Cod Autorizacion
    ADD COLUMN IF NOT EXISTS control_code varchar(255) NULL,         -- Cod Control
    ADD COLUMN IF NOT EXISTS advance_number varchar(255) NULL,       -- Number Anticipo
    ADD COLUMN IF NOT EXISTS exempt_amount numeric(18,2) NULL,       -- Importe valor exento
    ADD COLUMN IF NOT EXISTS discount_amount numeric(18,2) NULL,     -- Importe valor descuento
    ADD COLUMN IF NOT EXISTS exception_comment text NULL,
    ADD COLUMN IF NOT EXISTS pending_exception_comment text NULL,
    ADD COLUMN IF NOT EXISTS approver_comments text NULL,
    ADD COLUMN IF NOT EXISTS reject_reason text NULL,
    ADD COLUMN IF NOT EXISTS record_type varchar(100) NULL,          -- Tipo de registro
    ADD COLUMN IF NOT EXISTS exception_category varchar(100) NULL,   -- Categoria Excepcion
    ADD COLUMN IF NOT EXISTS rejection_category varchar(100) NULL,   -- Categoria Rechazo
    ADD COLUMN IF NOT EXISTS document_type varchar(100) NULL,        -- Tipo de documento
    ADD COLUMN IF NOT EXISTS sub_process varchar(100) NULL;          -- Subproceso
-- Turn Down path flag (as on SJO); read by the workflow engine
ALTER TABLE latam_v3.rospbu_invoices ADD COLUMN IF NOT EXISTS flow_turn_down boolean NOT NULL DEFAULT false;
-- Salesforce ROSPBU fields drawn on the invoice details page that had no column (H-PO-PD-010; types from the field metadata).
-- Empty for existing rows. OF Approver1..10 are user lookups; Benef. Alternativo is a Si / No picklist kept as text.
ALTER TABLE latam_v3.rospbu_invoices
    ADD COLUMN IF NOT EXISTS of_number numeric(18,0) NULL,           -- N de OF
    ADD COLUMN IF NOT EXISTS of_approver_1_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_1 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 1
    ADD COLUMN IF NOT EXISTS of_approver_2_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_2 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 2
    ADD COLUMN IF NOT EXISTS of_approver_3_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_3 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 3
    ADD COLUMN IF NOT EXISTS of_approver_4_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_4 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 4
    ADD COLUMN IF NOT EXISTS of_approver_5_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_5 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 5
    ADD COLUMN IF NOT EXISTS of_approver_6_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_6 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 6
    ADD COLUMN IF NOT EXISTS of_approver_7_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_7 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 7
    ADD COLUMN IF NOT EXISTS of_approver_8_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_8 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 8
    ADD COLUMN IF NOT EXISTS of_approver_9_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_9 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 9
    ADD COLUMN IF NOT EXISTS of_approver_10_id uuid NULL CONSTRAINT fk_rospbu_invoices_of_approver_10 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 10
    ADD COLUMN IF NOT EXISTS benef_alternativo varchar(100) NULL,    -- Benef. Alternativo (Si / No)
    ADD COLUMN IF NOT EXISTS benef_alternativo_name text NULL,       -- Benef. Alternativo name
    ADD COLUMN IF NOT EXISTS payment_term numeric(18,0) NULL;        -- Plazo de Pago

