-- =====================================================================
-- "LATAM_V2".udt_report_result - RESPONSE type: one report as the given user sees it
-- Returned by: usp_report_get, usp_report_create, usp_report_update, usp_report_subscribe (built by ufn_report_row)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_result AS (
    id               uuid,
    name             varchar(200),
    description      varchar(1000),
    is_public        boolean,
    is_owner         boolean,       -- created by the requesting user (may change / delete it)
    report_type      varchar(20),   -- INVOICES | INVOICE_HISTORY | GP_PO_LINES | GP_PO_IMPUTATION
    definition       jsonb,         -- columns, filters, time frame, grouping, sort (see "LATAM_V2".reports)
    created_by_id    uuid,
    created_by_name  varchar(200),
    created_at       timestamptz,
    updated_at       timestamptz,
    is_subscribed    boolean,       -- the requesting user subscribed
    last_viewed_at   timestamptz,   -- the requesting user's last view (NULL = never)
    folder_id        uuid,          -- report folder (NULL = none: private / is_public rules)
    folder_name      varchar(200),
    can_edit         boolean        -- the user may change / delete it: creator, Admin, or EDIT access to its folder
);
