-- =====================================================================
-- "LATAM_V2".udt_rospbu_invoice_input - REQUEST type: one row of ROSPBU Create Invoice / Bulk Upload
-- (p_invoices of usp_rospbu_invoice_create_batch, read with jsonb_populate_recordset).
-- Same keys as the old rospbu.udt_invoice_input (backend udtInvoiceInput + rospbuCreateColumns).
-- Changed: status is varchar(255) (ROSPBU_Estado__c picklist values are longer than 20).
-- Stored in "LATAM_V2".rospbu_invoice: see postgres/latam_v2/mapping/rospbu.md.
-- invoice_1a, invoice_2a, country_station, email_reception_date, tipo_operacion have no column and are ignored.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_rospbu_invoice_input CASCADE;
CREATE TYPE "LATAM_V2".udt_rospbu_invoice_input AS (
    row_no                integer,
    invoice_code          varchar(60),
    vendor_name           varchar(255),
    cuit                  varchar(20),
    country_station       varchar(160),
    invoice_1a            varchar(30),
    invoice_2a            varchar(30),
    amount                numeric(18,2),
    status                varchar(255),
    reception_date        date,
    email_reception_date  timestamp(0) with time zone,
    assigned_user_id      uuid,
    rospbu_country        varchar(150),
    rospbu_business_unit  varchar(150),
    rospbu_erp            varchar(150),
    retencion             varchar(50),
    codigo_imputacion     varchar(255),
    nro_ar                varchar(50),
    cantidad              numeric(18,2),
    producto              varchar(255),
    np                    varchar(4000),
    nro_remito            varchar(50),
    filial                varchar(100),
    additional_info       varchar(1000),
    numero_documento      varchar(50),
    general_comment       varchar(1000),
    invoice_date          date,
    centro_emisor         varchar(20),
    due_date              date,
    currency_code         varchar(3),
    po_number             varchar(50),
    instrumento_pago      varchar(100),
    timbrado              varchar(50),
    bp_number             varchar(50),
    numero_liquidacion    varchar(50),
    branch_plant          varchar(100),
    tipo_operacion        varchar(100)
);
