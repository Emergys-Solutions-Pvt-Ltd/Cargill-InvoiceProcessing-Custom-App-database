-- =====================================================================
-- "LATAM_V2".udt_report_field_result - RESPONSE type: one field of the report builder's Fields panel
-- Returned by: usp_report_field_list (from "LATAM_V2".ufn_report_catalog)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_field_result AS (
    field_key   text,       -- id used in a report definition (columns, filters, groupBy, sortBy, dateField)
    label       text,       -- English label (the UI translates the shared ones)
    data_type   text,       -- text | number | date | datetime | boolean
    group_name  text,       -- history | po | imputation (the report kind's own fields) | invoice (every app) | app (this app's own columns)
    sort_order  integer
);
