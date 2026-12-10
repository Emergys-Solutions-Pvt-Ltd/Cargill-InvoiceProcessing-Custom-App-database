-- =====================================================================
-- "LATAM_V2".udt_report_run_result - RESPONSE type: one page of a report's results
-- Returned by: usp_report_run (one row)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_run_result AS (
    columns      jsonb,     -- [{ "key", "label", "type" }] the definition's columns, in order
    group_by     jsonb,     -- { "key", "label", "type" } or NULL (no grouping)
    groups       jsonb,     -- [{ "value", "count" }] every group of the whole result, in order (NULL without grouping; at most 1000)
    rows         jsonb,     -- [{ "<field key>": value, ... }] this page; with grouping the group field is included
    total_items  integer,
    total_pages  integer,
    page         integer,
    page_size    integer
);
