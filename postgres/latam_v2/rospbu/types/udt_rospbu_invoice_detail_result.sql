-- =====================================================================
-- "LATAM_V2".udt_rospbu_invoice_detail_result - RESPONSE type of usp_rospbu_invoice_get_by_code
-- (same columns as old rospbu.udt_invoice_detail_result).
-- invoice = udt_invoice_result, attachments / line_items = '[]' (no LATAM_V2 table),
-- source_email = udt_invoice_email_result rebuilt from the invoice email columns (or NULL),
-- rospbu_fields = ufn_rospbu_invoice_fields.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_rospbu_invoice_detail_result CASCADE;
CREATE TYPE "LATAM_V2".udt_rospbu_invoice_detail_result AS (
    invoice        jsonb,
    attachments    jsonb,
    line_items     jsonb,
    source_email   jsonb,
    rospbu_fields  jsonb
);
