-- GENERATED from common/invoices/templates/types/udt_invoice_detail_result.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.udt_rospbu_invoice_detail_result - RESPONSE type: ROSPBU Invoice Detail screen in one row
-- Returned by: latam_v3.usp_rospbu_invoice_get_by_code (no row when the invoice does not exist)
-- Each column is JSON built from a typed row/array, giving one round trip instead of several result sets.
-- Columns after source_email are ROSPBU-specific (read by the backend's ROSPBU invoice extension).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_rospbu_invoice_detail_result AS (
    invoice        jsonb,                -- latam_v3.udt_invoice_result
    attachments    jsonb,                -- array of latam_v3.udt_attachment_result (primary first)
    line_items     jsonb,                -- array of latam_v3.udt_line_item_result
    source_email   jsonb,
    rospbu_fields  jsonb,                -- latam_v3.ufn_invoice_rospbu_fields (ROSPBU Invoice Edit fields)
    rospbu_details jsonb                 -- latam_v3.udt_invoice_rospbu_details_result (stored detail values, detail only)
);
