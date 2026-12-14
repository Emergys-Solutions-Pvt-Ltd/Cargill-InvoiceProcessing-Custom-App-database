-- =====================================================================
-- "LATAM_V2".udt_gp_invoice_detail_result - RESPONSE type of usp_gp_invoice_get_by_code
-- (old gpp.udt_invoice_detail_result). Every column is jsonb:
--   invoice      "LATAM_V2".udt_invoice_result
--   attachments  always '[]' (no attachment table in LATAM_V2)
--   line_items   always '[]' (no line item table in LATAM_V2)
--   source_email "LATAM_V2".udt_invoice_email_result rebuilt from the invoice's email columns, or NULL
--   ccpps        array of "LATAM_V2".udt_gp_ccpp_result
--   sf_fields    "LATAM_V2".udt_gp_invoice_sf_fields_result
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_gp_invoice_detail_result CASCADE;
CREATE TYPE "LATAM_V2".udt_gp_invoice_detail_result AS (
    invoice       jsonb,
    attachments   jsonb,
    line_items    jsonb,
    source_email  jsonb,
    ccpps         jsonb,
    sf_fields     jsonb
);
