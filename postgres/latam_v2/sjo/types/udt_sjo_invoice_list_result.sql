-- =====================================================================
-- "LATAM_V2".udt_sjo_invoice_list_result - RESPONSE type of usp_sjo_invoice_list (same columns as the old
-- sjo.udt_invoice_list_result): invoice = jsonb of "LATAM_V2".udt_invoice_result, paging, sjo_fields =
-- jsonb of "LATAM_V2".udt_sjo_invoice_fields_result.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_invoice_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_invoice_list_result AS (
    invoice       jsonb,
    total_items   integer,
    total_pages   integer,
    page          integer,
    page_size     integer,
    sjo_fields    jsonb
);
