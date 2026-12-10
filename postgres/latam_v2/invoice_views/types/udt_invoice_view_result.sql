-- =====================================================================
-- "LATAM_V2".udt_invoice_view_result - RESPONSE type: one invoice list view as the given user sees it
-- Returned by: usp_invoice_view_list (id NULL = the built-in "All Invoices" view), usp_invoice_view_create,
--              usp_invoice_view_update (built by ufn_invoice_view_row)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_invoice_view_result AS (
    id               uuid,          -- NULL = built-in "All Invoices"
    name             varchar(100),
    is_public        boolean,
    is_owner         boolean,       -- created by the requesting user (may change / delete it)
    definition       jsonb,         -- columns, filters, show, time frame, sort (see "LATAM_V2".invoice_views)
    created_by_id    uuid,
    created_by_name  varchar(200),
    created_at       timestamptz,
    updated_at       timestamptz
);
