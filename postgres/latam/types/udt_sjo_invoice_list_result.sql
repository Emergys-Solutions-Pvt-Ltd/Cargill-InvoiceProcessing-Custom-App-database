-- Formerly generated from per-app templates (retired 2026-12-23); adapted for the Salesforce sheet tables; edit this file directly.
-- =====================================================================
-- latam.udt_sjo_invoice_list_result - RESPONSE type: one page of SJO invoices plus paging metadata
-- Returned by: latam.usp_sjo_invoice_list. Paging columns repeat on every row; no rows = no matches.
-- Columns after page_size are SJO-specific (read by the backend's SJO invoice extension).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam.udt_sjo_invoice_list_result AS (
    invoice        jsonb,                -- latam.udt_invoice_result as JSON (keys = its column names)
    total_items    integer,
    total_pages    integer,
    page           integer,
    page_size      integer,
    sjo_fields     jsonb                 -- latam.udt_invoice_sjo_fields_result, NULL until the SJO fields are saved
);
