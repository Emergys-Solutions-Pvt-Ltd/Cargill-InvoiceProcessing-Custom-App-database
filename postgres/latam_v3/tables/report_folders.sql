-- =====================================================================
-- latam_v3.report_folders / report_folder_shares - report folders per application and who may use them
-- Salesforce: a report folder is shared with users (View / Edit). Here one folder per app at least (GP, ROSPBU, SJO):
--   subject_type APP_USERS = every user with access to the application (latam_v3.app_auth_user_applications)
--               TEAM      = members of team_id in that application (latam_v3.app_team_members)
--               USER      = user_id
--   access       VIEW = see and run the folder's reports; EDIT = also create / change / delete reports in it.
-- Admins (latam_v3.app_auth_users.role = 'Admin') and the folder's creator always have EDIT.
-- A report with folder_id NULL keeps the old rules (private to its creator, or is_public).
-- Depends on: latam_v3.app_applications, latam_v3.app_teams, latam_v3.app_auth_users
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.report_folders (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_folders PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_report_folders_app REFERENCES latam_v3.app_applications (id) ON DELETE CASCADE,
    name            varchar(200)    NOT NULL,
    description     varchar(1000)   NULL,
    sort_order      integer         NOT NULL DEFAULT 100,
    created_by      uuid            NULL CONSTRAINT fk_report_folders_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now()
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_folders_app_name ON latam_v3.report_folders (application_id, lower(name));

