-- Formerly generated from per-app templates (retired 2026-12-23); adapted for the Salesforce sheet tables; edit this file directly.
-- =====================================================================
-- latam.udt_gpp_invoice_list_result - RESPONSE type: one page of GPP invoices plus paging metadata
-- Returned by: latam.usp_gpp_invoice_list. Paging columns repeat on every row; no rows = no matches.
-- Columns after page_size are GPP-specific (read by the backend's GPP invoice extension).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam.udt_gpp_invoice_list_result AS (
    invoice        jsonb,                -- latam.udt_invoice_result as JSON (keys = its column names)
    total_items    integer,
    total_pages    integer,
    page           integer,
    page_size      integer
);
