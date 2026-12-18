-- =====================================================================
-- Per-app "Report" entry (the GP "Select Report Type" pop-up, the ROSPBU / SJO report list), as data.
-- Salesforce keeps the report ids per user profile in a custom setting and the Malt / BU decision in code; here:
--   report_user_groups       named groups of users of an application (GP: MALT, BU, HAS_TEAM)
--   report_user_group_rules  a user is in a group when ANY rule matches:
--                              ANY_TEAM = member of any team of the application's modules
--                              TEAM     = member of team_id          USER = the user user_id
--   report_entry_options     one pop-up choice (entry_key INVOICE / PO / HISTORY ...) or, with folder_id, a folder's report list.
--                            visible_to_group_codes: the user must be in ANY of them (NULL = every user of the app)
--   report_entry_targets     which report the choice opens: the first target (lowest priority) whose
--                            requires_group_codes the user is ALL in. The report is found by report_id, else by report_name.
-- Depends on: latam_v3.reports, latam_v3.report_folders, latam_v3.app_applications, latam_v3.app_teams, latam_v3.app_auth_users
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.report_user_groups (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_user_groups PRIMARY KEY,
    application_id  uuid          NOT NULL CONSTRAINT fk_report_user_groups_app REFERENCES latam_v3.app_applications (id) ON DELETE CASCADE,
    code            varchar(40)   NOT NULL,
    name            varchar(200)  NOT NULL,
    description     varchar(1000) NULL
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_user_groups_code ON latam_v3.report_user_groups (application_id, lower(code));

