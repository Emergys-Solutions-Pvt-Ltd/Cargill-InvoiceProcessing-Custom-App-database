-- =====================================================================
-- "LATAM_V2".udt_report_options_result - RESPONSE type: the run-page options of one report kind (Salesforce "Summarize information by",
-- "Show", "Time Frame" Date Field + Range), as the requesting user sees them. One row.
-- Returned by: usp_report_options
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_options_result AS (
    report_type    text,
    date_fields    jsonb,     -- [{ "key", "label", "type": date | datetime }] every date / datetime field of the kind (time frame Date Field)
    ranges         jsonb,     -- [{ "key", "label", "needsN", "fixedN", "needsDates", "group", "from", "to" }] (see usp_report_range_list)
    show_options   jsonb,     -- [{ "key": all | mine, "label": "All GP invoice" | "My GP invoice" ... }]
    group_fields   jsonb,     -- [{ "key", "label", "type", "granularities": [...] | null }] fields a report can be summarized by
    summary_fields jsonb,     -- [{ "key", "label", "aggregates": [sum, avg, min, max, count] }] number fields (column summaries)
    week_start     integer,   -- 0 = Sunday ... 6: first day of the week of this user (by language preference)
    fiscal_year_start_month integer   -- 1-12
);
