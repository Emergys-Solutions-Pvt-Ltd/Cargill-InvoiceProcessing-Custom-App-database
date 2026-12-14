-- =====================================================================
-- "LATAM_V2".udt_report_entry_result - RESPONSE type: one choice of the app's "Report" entry for a user
-- Returned by: usp_report_entry_list
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_entry_result AS (
    entry_key   text,      -- INVOICE | PO | HISTORY (GP) | REPORTS (folder list) ...
    label       text,
    kind        text,      -- REPORT (open report_id) | FOLDER (list the reports of folder_id)
    report_id   uuid,      -- the report to open; NULL when it does not exist (yet) in this app
    report_name text,      -- the configured report name, also when report_id is NULL
    folder_id   uuid,
    sort_order  integer
);
