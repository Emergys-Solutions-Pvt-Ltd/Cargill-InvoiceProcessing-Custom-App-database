-- Formerly generated from per-app templates (retired 2026-12-23); adapted for the Salesforce sheet tables; edit this file directly.
-- =====================================================================
-- latam.udt_gpp_invoice_detail_result - RESPONSE type: GPP Invoice Detail screen in one row
-- Returned by: latam.usp_gpp_invoice_get_by_code (no row when the invoice does not exist)
-- Each column is JSON built from a typed row/array, giving one round trip instead of several result sets.
-- Columns after source_email are GPP-specific (read by the backend's GPP invoice extension).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam.udt_gpp_invoice_detail_result AS (
    invoice        jsonb,                -- latam.udt_invoice_result
    attachments    jsonb,                -- array of latam.udt_attachment_result (primary first)
    line_items     jsonb,                -- array of latam.udt_line_item_result
    source_email   jsonb,                -- latam.udt_invoice_email_result, NULL when not received by email
    ccpps          jsonb,                -- array of latam.udt_gpp_ccpp_result
    sf_fields      jsonb                 -- latam.udt_gpp_invoice_sf_fields_result (legacy Salesforce fields)
);
