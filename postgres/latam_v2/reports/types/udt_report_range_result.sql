-- =====================================================================
-- "LATAM_V2".udt_report_range_result - RESPONSE type: one time frame range of the report builder / run page
-- Returned by: usp_report_range_list
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_range_result AS (
    range_key   text,      -- value of definition.range
    label       text,      -- English label
    needs_n     boolean,   -- the range needs definition.rangeN (a number)
    needs_dates boolean,   -- the range needs definition.from / to (custom)
    sort_order  integer,
    fixed_n     integer,   -- (appended) the n of a preset: range_key + rangeN = fixed_n (e.g. "Previous 2 FY"); NULL otherwise
    group_name  text,      -- (appended) Salesforce style group of the list: Custom, Day, Week, Month, Quarter, Year, Fiscal Quarter, Fiscal Year, Days, ...
    d_from      date,      -- (appended) first day today (needs_n / needs_dates ranges: NULL; all-time: NULL), for the requesting user's week start
    d_to        date       -- (appended) last day
);
