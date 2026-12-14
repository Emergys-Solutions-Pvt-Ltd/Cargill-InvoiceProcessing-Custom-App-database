-- =====================================================================
-- "LATAM_V2".udt_report_folder_result - RESPONSE type: one report folder as the given user sees it
-- Returned by: usp_report_folder_list, usp_report_folder_save
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE "LATAM_V2".udt_report_folder_result AS (
    id               uuid,
    application_code text,
    name             varchar(200),
    description      varchar(1000),
    sort_order       integer,
    access           text,      -- EDIT | VIEW (the requesting user)
    report_count     integer,   -- reports of the folder the user can see
    shares           jsonb      -- [{ "type": APP_USERS | TEAM | USER, "teamId", "userId", "access": VIEW | EDIT }]
);
