-- GENERATED from common/invoices/templates/tables/40_{{T}}.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.gpp_invoices - GPP invoices (Invoices grid, Create / Bulk upload, Invoice Details)
-- Every app has its own invoice table; invoice ids are unique per app.
-- Common core columns (identical in gpp / sjo / rospbu) + the GPP fields.
-- Depends on: latam_v3.app_modules, latam_v3.app_vendors, latam_v3.app_country_stations, latam_v3.app_statuses, latam_v3.app_processes,
--             latam_v3.app_cities, latam_v3.app_teams, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.gpp_invoices (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_gpp_invoices PRIMARY KEY,
    invoice_code                varchar(60)     NOT NULL CONSTRAINT uq_gpp_invoices_code UNIQUE,   -- public id, unique within GPP
    module_id                   uuid         NOT NULL CONSTRAINT fk_gpp_invoices_module  REFERENCES latam_v3.app_modules (id),
    vendor_id                   uuid         NULL     CONSTRAINT fk_gpp_invoices_vendor  REFERENCES latam_v3.app_vendors (id),
    station_id                  uuid         NULL     CONSTRAINT fk_gpp_invoices_station REFERENCES latam_v3.app_country_stations (id),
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
    amount                      numeric(18,2)   NOT NULL CONSTRAINT ck_gpp_invoices_amount CHECK (amount >= 0),
    invoice_subtotal            numeric(18,2)   NULL,
    invoice_subtotal_with_tax   numeric(18,2)   NULL,
    status                      varchar(60)     NOT NULL DEFAULT 'Pending'
                                CONSTRAINT fk_gpp_invoices_status REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE,
    reception_date              date            NOT NULL,
    email_reception_date        timestamptz(0)  NULL,
    -- Workflow / Super User fields (Invoice Details page)
    process_id                  uuid         NULL CONSTRAINT fk_gpp_invoices_process          REFERENCES latam_v3.app_processes (id),
    origin_city_id              uuid         NULL CONSTRAINT fk_gpp_invoices_origin_city      REFERENCES latam_v3.app_cities (id),
    destination_city_id         uuid         NULL CONSTRAINT fk_gpp_invoices_destination_city REFERENCES latam_v3.app_cities (id),
    team_id                     uuid         NULL CONSTRAINT fk_gpp_invoices_team             REFERENCES latam_v3.app_teams (id),   -- owning team (GP Stage is the separate stage column)
    assigned_user_id            uuid         NULL CONSTRAINT fk_gpp_invoices_assigned_user    REFERENCES latam_v3.app_auth_users (id),
    claim_number                numeric(18,2)   NOT NULL DEFAULT 0 CONSTRAINT ck_gpp_invoices_claim_number CHECK (claim_number >= 0),
    additional_info             varchar(1000)   NULL,
    filenet_id                  varchar(60)     NULL,           -- document id in IBM FileNet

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

    created_by                  uuid         NULL CONSTRAINT fk_gpp_invoices_created_by REFERENCES latam_v3.app_auth_users (id),
    updated_by                  uuid         NULL CONSTRAINT fk_gpp_invoices_updated_by REFERENCES latam_v3.app_auth_users (id),
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_gpp_invoices_module_status   ON latam_v3.gpp_invoices (module_id, status) INCLUDE (reception_date, amount);
CREATE INDEX IF NOT EXISTS ix_gpp_invoices_module_received ON latam_v3.gpp_invoices (module_id, reception_date DESC);
CREATE INDEX IF NOT EXISTS ix_gpp_invoices_vendor          ON latam_v3.gpp_invoices (vendor_id);
CREATE INDEX IF NOT EXISTS ix_gpp_invoices_team            ON latam_v3.gpp_invoices (team_id);
CREATE INDEX IF NOT EXISTS ix_gpp_invoices_assigned_user   ON latam_v3.gpp_invoices (assigned_user_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- Phase 1 workflow engine (latam_v3.usp_invoice_transition): optimistic-lock version, every write adds 1
ALTER TABLE latam_v3.gpp_invoices ADD COLUMN IF NOT EXISTS row_version integer NOT NULL DEFAULT 1;

-- GP Stage (BRD 5.6), set by the workflow engine. varchar(60) after common/workflow/migrations/widen_status_codes.sql
ALTER TABLE latam_v3.gpp_invoices ADD COLUMN IF NOT EXISTS stage varchar(60) NULL;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE connamespace = 'latam_v3'::regnamespace AND conname = 'fk_gpp_invoices_stage') THEN
        ALTER TABLE latam_v3.gpp_invoices ADD CONSTRAINT fk_gpp_invoices_stage FOREIGN KEY (stage) REFERENCES latam_v3.app_statuses (code) ON UPDATE CASCADE;
    END IF;
END $$;

