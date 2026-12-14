-- =====================================================================
-- "LATAM_V2".udt_sjo_invoice_input - REQUEST type: one row of usp_sjo_invoice_create_batch's p_invoices
-- (jsonb_populate_recordset). Same keys as the old sjo.udt_invoice_input, so the backend payload is unchanged.
-- Changed: invoice_code / status are wider (SJO_Estado__c values are up to 27 characters, "Name" is 255).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_invoice_input CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_invoice_input AS (
    row_no                 integer,
    invoice_code           varchar(255),
    vendor_name            varchar(255),
    cuit                   varchar(20),
    country_station        varchar(160),
    invoice_1a             varchar(30),
    invoice_2a             varchar(30),
    amount                 numeric(18,2),
    status                 varchar(255),
    reception_date         date,
    email_reception_date   timestamp(0) with time zone,
    assigned_user_id       uuid,
    sjo_country            varchar(150),
    sjo_business_unit      varchar(150),
    sjo_erp                varchar(150),
    id_fiscal              varchar(30),
    ab_number              varchar(30),
    ab_name                varchar(255),
    flow_turn_down         boolean,
    critical_vendor        boolean,
    urgent_invoice         boolean
);
