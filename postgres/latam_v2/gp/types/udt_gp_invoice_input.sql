-- =====================================================================
-- "LATAM_V2".udt_gp_invoice_input - REQUEST type: one row of usp_gp_invoice_create_batch's p_invoices
-- (jsonb_populate_recordset). Same columns as the old gpp.udt_invoice_input; text columns widened to the
-- gp_invoice column sizes (varchar 255).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_gp_invoice_input CASCADE;
CREATE TYPE "LATAM_V2".udt_gp_invoice_input AS (
    row_no                integer,
    invoice_code          varchar(255),
    vendor_name           varchar(255),
    cuit                  varchar(255),
    country_station       varchar(255),
    invoice_1a            varchar(30),
    invoice_2a            varchar(30),
    amount                numeric(18,2),
    status                varchar(255),
    reception_date        date,
    email_reception_date  timestamp(0) with time zone,
    assigned_user_id      uuid
);
