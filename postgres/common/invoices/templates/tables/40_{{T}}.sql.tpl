-- =====================================================================
-- latam_v3.{{T}} - {{APP}} invoices (Invoices grid, Create / Bulk upload, Invoice Details)
-- Every app has its own invoice table; invoice ids are unique per app.
-- Common core columns (identical in gpp / sjo / rospbu) + the {{APP}} fields.
-- Depends on: latam_v3.app_modules, latam_v3.app_vendors, latam_v3.app_country_stations, latam_v3.app_statuses, latam_v3.app_processes,
--             latam_v3.app_cities, latam_v3.app_teams, latam_v3.app_auth_users{{#rospbu}}, latam_v3.app_countries, latam_v3.app_business_units, latam_v3.sjo_erp_systems{{/rospbu}}{{#sjo}}, latam_v3.app_countries, latam_v3.app_business_units, latam_v3.sjo_erp_systems{{/sjo}}
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.{{T}} (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_{{T}} PRIMARY KEY,
    invoice_code                varchar(60)     NOT NULL CONSTRAINT uq_{{T}}_code UNIQUE,   -- public id, unique within {{APP}}
    module_id                   uuid         NOT NULL CONSTRAINT fk_{{T}}_module  REFERENCES latam_v3.app_modules (id),
    vendor_id                   uuid         NULL     CONSTRAINT fk_{{T}}_vendor  REFERENCES latam_v3.app_vendors (id),
    station_id                  uuid         NULL     CONSTRAINT fk_{{T}}_station REFERENCES latam_v3.app_country_stations (id),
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
    amount                      numeric(18,2)   NOT NULL CONSTRAINT ck_{{T}}_amount CHECK (amount >= 0),
    invoice_subtotal            numeric(18,2)   NULL,
    invoice_subtotal_with_tax   numeric(18,2)   NULL,
    status                      varchar(60)     NOT NULL DEFAULT 'Pending'
                                CONSTRAINT fk_{{T}}_status REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE,
    reception_date              date            NOT NULL,
    email_reception_date        timestamptz(0)  NULL,
    -- Workflow / Super User fields (Invoice Details page)
    process_id                  uuid         NULL CONSTRAINT fk_{{T}}_process          REFERENCES latam_v3.app_processes (id),
    origin_city_id              uuid         NULL CONSTRAINT fk_{{T}}_origin_city      REFERENCES latam_v3.app_cities (id),
    destination_city_id         uuid         NULL CONSTRAINT fk_{{T}}_destination_city REFERENCES latam_v3.app_cities (id),
    team_id                     uuid         NULL CONSTRAINT fk_{{T}}_team             REFERENCES latam_v3.app_teams (id),   -- owning team (GP Stage is the separate stage column)
    assigned_user_id            uuid         NULL CONSTRAINT fk_{{T}}_assigned_user    REFERENCES latam_v3.app_auth_users (id),
    claim_number                numeric(18,2)   NOT NULL DEFAULT 0 CONSTRAINT ck_{{T}}_claim_number CHECK (claim_number >= 0),
    additional_info             varchar(1000)   NULL,
    filenet_id                  varchar(60)     NULL,           -- document id in IBM FileNet
{{#gpp}}
    -- GPP: legacy Salesforce "GP Invoice" fields (formerly gpp.invoice_sf_fields)
    invoice_1a_2a_cancel            varchar(50)     NULL,
    first_invoice_number_cancel     varchar(5)      NULL,
    second_invoice_number_cancel    varchar(8)      NULL,
    ab_number                       varchar(255)    NULL,
    accounting_register             numeric(18,0)   NULL,
    code_of_imputation              varchar(255)    NULL,
    code_of_imputation_str          varchar(255)    NULL,
    gp_code_of_imputation           text            NULL,
    cost_center                     numeric(18,0)   NULL,
    jde_number                      varchar(20)     NULL,
    nro_de_o6                       varchar(255)    NULL,
    po_number                       varchar(255)    NULL,
    x1_number                       varchar(255)    NULL,
    owner_legacy_id                 text            NULL,
    user_legacy_id                  text            NULL,
    ros_cuit_legacy_id              text            NULL,
    adjustment_approval             varchar(100)    NULL,
    branch_plant                    varchar(100)    NULL,
    center                          varchar(100)    NULL,
    code_type                       varchar(100)    NULL,
    drei                            varchar(100)    NULL,
    adjustment_doc                  varchar(100)    NULL,
    installment_payment             varchar(100)    NULL,
    invoice_type                    varchar(100)    NULL,
    order_type                      varchar(100)    NULL,
    pending_reason                  varchar(100)    NULL,
    reject_reason                   varchar(100)    NULL,
    sub_process                     varchar(100)    NULL,
    producto                        varchar(100)    NULL,
    area                            text            NULL,
    cbs_observation                 text            NULL,
    computation_formula             text            NULL,
    expense_type                    text            NULL,
    description                     text            NULL,
    admin_observation               varchar(255)    NULL,
    approval_observation            varchar(255)    NULL,
    attachment_name_before_change   varchar(255)    NULL,
    credit_note_comments            varchar(255)    NULL,
    distribution_type               varchar(255)    NULL,
    notes                           varchar(255)    NULL,
    observation                     varchar(255)    NULL,
    reject_observation              varchar(255)    NULL,
    client_email                    varchar(255)    NULL,
    admin_approved_date             timestamptz(0)  NULL,
    approval_date                   timestamptz(0)  NULL,
    cae_expiration_date             date            NULL,
    processed_date                  timestamptz(0)  NULL,
    rejection_date                  timestamptz(0)  NULL,
    due_date_invoice                date            NULL,
    cae_number                      numeric(15,0)   NULL,
    exchange_rate                   numeric(16,2)   NULL,
    payment_term                    numeric(16,2)   NULL,
    cantidad                        numeric(18,0)   NULL,
    is_boortmal_invoice             boolean         NOT NULL DEFAULT false,
    bu_employee_approver_done       boolean         NOT NULL DEFAULT false,
    is_distribution                 boolean         NOT NULL DEFAULT false,
    is_downloaded_invoice           boolean         NOT NULL DEFAULT false,
    has_po                          boolean         NOT NULL DEFAULT false,
    is_high_priority                boolean         NOT NULL DEFAULT false,
    is_invoice_paid                 boolean         NOT NULL DEFAULT false,
    need_approval                   boolean         NOT NULL DEFAULT false,
    po_attached                     boolean         NOT NULL DEFAULT false,
    vip_control_done                boolean         NOT NULL DEFAULT false,
{{/gpp}}
{{#sjo}}
    -- SJO fields (formerly sjo.invoice_sjo_fields). NULL for invoices imported by SAP / OnBase until
    -- saved in Invoice Details; Create Invoice and Details "Save" require country, BU, ERP, ID Fiscal.
    country_id                  uuid         NULL CONSTRAINT fk_{{T}}_country REFERENCES latam_v3.app_countries (id),
    business_unit_id            uuid         NULL CONSTRAINT fk_{{T}}_bu      REFERENCES latam_v3.app_business_units (id),
    erp_system_id               uuid         NULL CONSTRAINT fk_{{T}}_erp     REFERENCES latam_v3.sjo_erp_systems (id),
    id_fiscal                   varchar(30)     NULL,           -- vendor tax id, e.g. 135266470
    ab_number                   varchar(30)     NULL,           -- JDE Address Book number, e.g. 39102783
    ab_name                     varchar(255)    NULL,           -- Address Book name, e.g. CITIBANK NA
    flow_turn_down              boolean         NOT NULL DEFAULT false,
    critical_vendor             boolean         NOT NULL DEFAULT false,
    urgent_invoice              boolean         NOT NULL DEFAULT false,
{{/sjo}}
{{#rospbu}}
    -- ROSPBU fields ("ROSPBU Invoice Edit" page). Total de la FC = amount, Fecha de Fc = invoice_date,
    -- Moneda de la Fc = currency_code, Adicional Info = additional_info (common columns). All optional.
    country_id                  uuid         NULL CONSTRAINT fk_{{T}}_country REFERENCES latam_v3.app_countries (id),        -- Pais
    business_unit_id            uuid         NULL CONSTRAINT fk_{{T}}_bu      REFERENCES latam_v3.app_business_units (id),   -- BU
    erp_system_id               uuid         NULL CONSTRAINT fk_{{T}}_erp     REFERENCES latam_v3.sjo_erp_systems (id),      -- ERP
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
{{/rospbu}}
    created_by                  uuid         NULL CONSTRAINT fk_{{T}}_created_by REFERENCES latam_v3.app_auth_users (id),
    updated_by                  uuid         NULL CONSTRAINT fk_{{T}}_updated_by REFERENCES latam_v3.app_auth_users (id),
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now(){{#sjo}},
    CONSTRAINT ck_{{T}}_id_fiscal CHECK (id_fiscal IS NULL OR btrim(id_fiscal) <> ''){{/sjo}}
);

CREATE INDEX IF NOT EXISTS ix_{{T}}_module_status   ON latam_v3.{{T}} (module_id, status) INCLUDE (reception_date, amount);
CREATE INDEX IF NOT EXISTS ix_{{T}}_module_received ON latam_v3.{{T}} (module_id, reception_date DESC);
CREATE INDEX IF NOT EXISTS ix_{{T}}_vendor          ON latam_v3.{{T}} (vendor_id);
CREATE INDEX IF NOT EXISTS ix_{{T}}_team            ON latam_v3.{{T}} (team_id);
CREATE INDEX IF NOT EXISTS ix_{{T}}_assigned_user   ON latam_v3.{{T}} (assigned_user_id);
{{#sjo}}
CREATE INDEX IF NOT EXISTS ix_{{T}}_id_fiscal       ON latam_v3.{{T}} (id_fiscal);
{{/sjo}}

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
{{#rospbu}}
-- ROSPBU fields (databases created before they existed)
ALTER TABLE latam_v3.{{T}}
    ADD COLUMN IF NOT EXISTS country_id uuid NULL CONSTRAINT fk_{{T}}_country REFERENCES latam_v3.app_countries (id),
    ADD COLUMN IF NOT EXISTS business_unit_id uuid NULL CONSTRAINT fk_{{T}}_bu REFERENCES latam_v3.app_business_units (id),
    ADD COLUMN IF NOT EXISTS erp_system_id uuid NULL CONSTRAINT fk_{{T}}_erp REFERENCES latam_v3.sjo_erp_systems (id),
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
{{/rospbu}}

-- Phase 1 workflow engine (latam_v3.usp_invoice_transition): optimistic-lock version, every write adds 1
ALTER TABLE latam_v3.{{T}} ADD COLUMN IF NOT EXISTS row_version integer NOT NULL DEFAULT 1;
{{#gpp}}
-- GP Stage (BRD 5.6), set by the workflow engine. varchar(60) after common/workflow/migrations/widen_status_codes.sql
ALTER TABLE latam_v3.{{T}} ADD COLUMN IF NOT EXISTS stage varchar(60) NULL;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE connamespace = 'latam_v3'::regnamespace AND conname = 'fk_{{T}}_stage') THEN
        ALTER TABLE latam_v3.{{T}} ADD CONSTRAINT fk_{{T}}_stage FOREIGN KEY (stage) REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE;
    END IF;
END $$;
{{/gpp}}
{{#rospbu}}
-- Fields of the Salesforce ROSPBU invoice that had no column (report fields, shared/handoffs H-PO-PD-005).
-- Empty for existing rows. Picklists are plain text like retencion / tipo_operacion; user lookups reference latam_v3.app_auth_users.
ALTER TABLE latam_v3.{{T}}
    ADD COLUMN IF NOT EXISTS urgent boolean NOT NULL DEFAULT false,                 -- Urgente
    ADD COLUMN IF NOT EXISTS is_exception boolean NOT NULL DEFAULT false,           -- isException
    ADD COLUMN IF NOT EXISTS is_pending_exception boolean NOT NULL DEFAULT false,   -- is_pending_Exception
    ADD COLUMN IF NOT EXISTS contains_vat boolean NOT NULL DEFAULT false,           -- Contiene IVA
    ADD COLUMN IF NOT EXISTS advance_payment boolean NOT NULL DEFAULT false,        -- Anticipo
    ADD COLUMN IF NOT EXISTS coding_user_id uuid NULL CONSTRAINT fk_{{T}}_coding_user REFERENCES latam_v3.app_auth_users (id),   -- Specific User
    ADD COLUMN IF NOT EXISTS bu_user_id uuid NULL CONSTRAINT fk_{{T}}_bu_user REFERENCES latam_v3.app_auth_users (id),           -- Usuario BU
    ADD COLUMN IF NOT EXISTS user_id uuid NULL CONSTRAINT fk_{{T}}_user REFERENCES latam_v3.app_auth_users (id),                 -- User
    ADD COLUMN IF NOT EXISTS approver_id uuid NULL CONSTRAINT fk_{{T}}_approver REFERENCES latam_v3.app_auth_users (id),         -- Approver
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
ALTER TABLE latam_v3.{{T}} ADD COLUMN IF NOT EXISTS flow_turn_down boolean NOT NULL DEFAULT false;
-- Salesforce ROSPBU fields drawn on the invoice details page that had no column (H-PO-PD-010; types from the field metadata).
-- Empty for existing rows. OF Approver1..10 are user lookups; Benef. Alternativo is a Si / No picklist kept as text.
ALTER TABLE latam_v3.{{T}}
    ADD COLUMN IF NOT EXISTS of_number numeric(18,0) NULL,           -- N de OF
    ADD COLUMN IF NOT EXISTS of_approver_1_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_1 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 1
    ADD COLUMN IF NOT EXISTS of_approver_2_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_2 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 2
    ADD COLUMN IF NOT EXISTS of_approver_3_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_3 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 3
    ADD COLUMN IF NOT EXISTS of_approver_4_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_4 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 4
    ADD COLUMN IF NOT EXISTS of_approver_5_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_5 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 5
    ADD COLUMN IF NOT EXISTS of_approver_6_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_6 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 6
    ADD COLUMN IF NOT EXISTS of_approver_7_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_7 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 7
    ADD COLUMN IF NOT EXISTS of_approver_8_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_8 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 8
    ADD COLUMN IF NOT EXISTS of_approver_9_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_9 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 9
    ADD COLUMN IF NOT EXISTS of_approver_10_id uuid NULL CONSTRAINT fk_{{T}}_of_approver_10 REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 10
    ADD COLUMN IF NOT EXISTS benef_alternativo varchar(100) NULL,    -- Benef. Alternativo (Si / No)
    ADD COLUMN IF NOT EXISTS benef_alternativo_name text NULL,       -- Benef. Alternativo name
    ADD COLUMN IF NOT EXISTS payment_term numeric(18,0) NULL;        -- Plazo de Pago
{{/rospbu}}
{{#sjo}}
-- Fields of the Salesforce SJO invoice that had no column (report fields, H-PO-PD-007). Empty for existing rows.
-- Picklists are plain text; user lookups reference latam_v3.app_auth_users; the "of the fiscal id" ones are copies of the fiscal-id record's value.
ALTER TABLE latam_v3.{{T}}
    ADD COLUMN IF NOT EXISTS record_type varchar(100),   -- Tipo de registro
    ADD COLUMN IF NOT EXISTS po_number text,   -- PO Number
    ADD COLUMN IF NOT EXISTS of_number numeric(18,0),   -- N de OF
    ADD COLUMN IF NOT EXISTS cuit_due_date date,   -- CUIT Fecha de vencimiento de la fact
    ADD COLUMN IF NOT EXISTS numero_documento varchar(50),   -- N de documento
    ADD COLUMN IF NOT EXISTS general_comment varchar(1000),   -- General Comments
    ADD COLUMN IF NOT EXISTS bu_user_id uuid NULL CONSTRAINT fk_{{T}}_bu_user REFERENCES latam_v3.app_auth_users (id),   -- Usuario BU
    ADD COLUMN IF NOT EXISTS exception_comment text,
    ADD COLUMN IF NOT EXISTS exception_category varchar(100),   -- Categoria Excepcion
    ADD COLUMN IF NOT EXISTS pending_exception_comment text,
    ADD COLUMN IF NOT EXISTS onbase_folder varchar(255),   -- Carpeta de OnBase
    ADD COLUMN IF NOT EXISTS sub_process varchar(100),   -- Subproceso
    ADD COLUMN IF NOT EXISTS rejection_category varchar(100),   -- Categoria Rechazo
    ADD COLUMN IF NOT EXISTS payment_instrument_cuit varchar(255),   -- Inst Pago (of the fiscal id)
    ADD COLUMN IF NOT EXISTS coding_user_id uuid NULL CONSTRAINT fk_{{T}}_coding_user REFERENCES latam_v3.app_auth_users (id),   -- Specific User
    ADD COLUMN IF NOT EXISTS coding_completed boolean NOT NULL DEFAULT false,   -- Coding Completed
    ADD COLUMN IF NOT EXISTS reject_reason text,
    ADD COLUMN IF NOT EXISTS rfc_receptor varchar(255),   -- RFC Receptor
    ADD COLUMN IF NOT EXISTS client_email varchar(255),
    ADD COLUMN IF NOT EXISTS instruction varchar(100),   -- Instruction
    ADD COLUMN IF NOT EXISTS user_id uuid NULL CONSTRAINT fk_{{T}}_user REFERENCES latam_v3.app_auth_users (id),   -- User
    ADD COLUMN IF NOT EXISTS approver_id uuid NULL CONSTRAINT fk_{{T}}_approver REFERENCES latam_v3.app_auth_users (id),   -- Approver
    ADD COLUMN IF NOT EXISTS document_type varchar(100),   -- Tipo de documento
    ADD COLUMN IF NOT EXISTS folio varchar(255),   -- Folio
    ADD COLUMN IF NOT EXISTS approver_comments text,
    ADD COLUMN IF NOT EXISTS receiving_company varchar(255),   -- Empresa Receptora
    ADD COLUMN IF NOT EXISTS payment_form numeric(18,2),   -- Forma de Pago
    ADD COLUMN IF NOT EXISTS payment_method varchar(255),   -- Metodo de Pago
    ADD COLUMN IF NOT EXISTS status_ap varchar(255),   -- Status AP
    ADD COLUMN IF NOT EXISTS json_request_body text,   -- JSON Request Body
    ADD COLUMN IF NOT EXISTS of_approver_id uuid NULL CONSTRAINT fk_{{T}}_of_approver REFERENCES latam_v3.app_auth_users (id),   -- OF Approver 1
    ADD COLUMN IF NOT EXISTS payment_term_cuit numeric(18,2),   -- Plazo de Pago (of the fiscal id)
    ADD COLUMN IF NOT EXISTS payment_term numeric(18,2),   -- Plazo de Pago
    ADD COLUMN IF NOT EXISTS po_completed boolean NOT NULL DEFAULT false,   -- PO Completed
    ADD COLUMN IF NOT EXISTS is_pending_exception boolean NOT NULL DEFAULT false,   -- is_pending_Exception
    ADD COLUMN IF NOT EXISTS payment_instrument varchar(255);   -- Inst De Pago
{{/sjo}}
