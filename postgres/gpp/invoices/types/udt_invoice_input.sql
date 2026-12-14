-- GENERATED from common/invoices/templates/types/udt_invoice_input.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.udt_gpp_invoice_input - REQUEST type: one GPP invoice to create (Create Invoice / Bulk Upload)
-- Used by: latam_v3.usp_gpp_invoice_create_batch(p_invoices jsonb) - the JSON array is converted
-- with jsonb_populate_recordset(NULL::latam_v3.udt_gpp_invoice_input, ...), so keys must match.
-- country_station is the UI value "CCC - Station Name".

-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_gpp_invoice_input AS (
    row_no                  integer,              -- position in the request, for ordering / error reporting
    invoice_code            varchar(60),
    vendor_name             varchar(255),
    cuit                    varchar(20),
    country_station         varchar(160),
    invoice_1a              varchar(30),
    invoice_2a              varchar(30),
    amount                  numeric(18,2),
    status                  varchar(60),
    reception_date          date,
    email_reception_date    timestamptz(0),
    assigned_user_id        uuid
);
