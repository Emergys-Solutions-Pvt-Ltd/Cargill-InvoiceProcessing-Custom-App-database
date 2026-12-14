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

CREATE TABLE IF NOT EXISTS latam_v3.report_user_group_rules (
    id         uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_user_group_rules PRIMARY KEY,
    group_id   uuid         NOT NULL CONSTRAINT fk_report_user_group_rules_group REFERENCES latam_v3.report_user_groups (id) ON DELETE CASCADE,
    rule_kind  varchar(20)  NOT NULL CONSTRAINT ck_report_user_group_rules_kind CHECK (rule_kind IN ('ANY_TEAM', 'TEAM', 'USER')),
    team_id    uuid         NULL CONSTRAINT fk_report_user_group_rules_team REFERENCES latam_v3.app_teams (id) ON DELETE CASCADE,
    user_id    uuid         NULL CONSTRAINT fk_report_user_group_rules_user REFERENCES latam_v3.app_auth_users (id) ON DELETE CASCADE,
    CONSTRAINT ck_report_user_group_rules_subject CHECK (
        (rule_kind = 'ANY_TEAM' AND team_id IS NULL AND user_id IS NULL)
        OR (rule_kind = 'TEAM' AND team_id IS NOT NULL AND user_id IS NULL)
        OR (rule_kind = 'USER' AND user_id IS NOT NULL AND team_id IS NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_user_group_rules
    ON latam_v3.report_user_group_rules (group_id, rule_kind, coalesce(team_id, user_id, '00000000-0000-0000-0000-000000000000'::uuid));

CREATE TABLE IF NOT EXISTS latam_v3.report_entry_options (
    id                     uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_entry_options PRIMARY KEY,
    application_id         uuid          NOT NULL CONSTRAINT fk_report_entry_options_app REFERENCES latam_v3.app_applications (id) ON DELETE CASCADE,
    entry_key              varchar(40)   NOT NULL,
    label                  varchar(200)  NOT NULL,
    sort_order             integer       NOT NULL DEFAULT 100,
    visible_to_group_codes text[]        NULL,
    folder_id              uuid          NULL CONSTRAINT fk_report_entry_options_folder REFERENCES latam_v3.report_folders (id) ON DELETE CASCADE,
    is_active              boolean       NOT NULL DEFAULT true
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_entry_options_key ON latam_v3.report_entry_options (application_id, upper(entry_key));

CREATE TABLE IF NOT EXISTS latam_v3.report_entry_targets (
    id                   uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_entry_targets PRIMARY KEY,
    option_id            uuid          NOT NULL CONSTRAINT fk_report_entry_targets_option REFERENCES latam_v3.report_entry_options (id) ON DELETE CASCADE,
    priority             integer       NOT NULL DEFAULT 100,
    requires_group_codes text[]        NOT NULL DEFAULT '{}',
    report_id            uuid          NULL CONSTRAINT fk_report_entry_targets_report REFERENCES latam_v3.reports (id) ON DELETE SET NULL,
    report_name          varchar(200)  NULL,
    CONSTRAINT ck_report_entry_targets_report CHECK (report_id IS NOT NULL OR report_name IS NOT NULL)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_entry_targets_priority ON latam_v3.report_entry_targets (option_id, priority);
