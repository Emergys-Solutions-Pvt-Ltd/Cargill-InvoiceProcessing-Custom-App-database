-- =====================================================================
-- "LATAM_V2".udt_sjo_invoice_detail_result - RESPONSE type of usp_sjo_invoice_get_by_code (same columns as the
-- old sjo.udt_invoice_detail_result). attachments / line_items are always '[]' (no LATAM_V2 table);
-- source_email = jsonb of "LATAM_V2".udt_invoice_email_result rebuilt from the invoice's email columns.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_invoice_detail_result CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_invoice_detail_result AS (
    invoice        jsonb,
    attachments    jsonb,
    line_items     jsonb,
    source_email   jsonb,
    sjo_fields     jsonb
);
