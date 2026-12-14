-- =====================================================================
-- "LATAM_V2".udt_report_list_result - RESPONSE type: one page of the Reports list plus paging metadata
-- Returned by: usp_report_list. Paging columns repeat on every row; no rows = no matches.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_list_result AS (
    id               uuid,
    name             varchar(200),
    description      varchar(1000),
    is_public        boolean,
    is_owner         boolean,
    report_type      varchar(20),   -- INVOICES | INVOICE_HISTORY | GP_PO_LINES | GP_PO_IMPUTATION
    created_by_id    uuid,
    created_by_name  varchar(200),
    created_at       timestamptz,
    is_subscribed    boolean,
    last_viewed_at   timestamptz,
    total_items      integer,
    total_pages      integer,
    page             integer,
    page_size        integer,
    folder_id        uuid,
    folder_name      varchar(200),
    can_edit         boolean
);
