-- =====================================================================
-- "LATAM_V2".udt_report_run_result - RESPONSE type: one page of a report's results
-- Returned by: usp_report_run, usp_invoice_view_run (one row)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- Report builder v2 added the last four fields (new keys only; the first eight are as before).
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_run_result AS (
    columns       jsonb,     -- [{ "key", "label", "type" }] the definition's columns, in order
    group_by      jsonb,     -- { "key", "label", "type" } of the first grouping, or NULL (no grouping)
    groups        jsonb,     -- [{ "value", "count" }] every group of level 1 of the whole result (NULL without grouping)
    rows          jsonb,     -- [{ "<field key>": value, "__g1": <group 1 value>, "__g2": ... }] this page; empty when showDetails = false
    total_items   integer,   -- number of detail rows of the whole result
    total_pages   integer,
    page          integer,
    page_size     integer,   -- 0 when all rows were asked for (export)
    groupings     jsonb,     -- [{ "key", "label", "type", "granularity", "sort" }] 0-2 levels, or []
    group_headers jsonb,     -- [{ "level": 1|2, "path": [<value of level 1>, <level 2>], "count": n,
                             --    "summary": { "<column key>": { "sum": ..., "avg": ... } } }] whole result: all level 1 headers, then all level 2 headers, each in display order; [] without grouping
                             --    a row belongs to the header whose path equals its __g1 (, __g2); date groups: "YYYY-MM-DD" / "YYYY-MM" / "YYYY-Qn" / "YYYY"
    grand_total   jsonb,     -- { "count": n, "summary": { "<column key>": { "<fn>": value } } } of the whole result
    options       jsonb      -- { "format": "tabular" | "summary", "showDetails", "subtotals", "grandTotal" } as resolved
);
