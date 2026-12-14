-- =====================================================================
-- "LATAM_V2".udt_report_setting_result - RESPONSE type: one report builder setting
-- Returned by: usp_report_setting_list, usp_report_setting_save
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_setting_result AS (
    key         text,    -- fiscal_year_start_month | default_week_start | week_start.<language>
    value       text,
    description text
);
