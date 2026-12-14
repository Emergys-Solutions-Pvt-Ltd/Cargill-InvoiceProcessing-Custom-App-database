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

CREATE TABLE IF NOT EXISTS latam_v3.report_folder_shares (
    id            uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_folder_shares PRIMARY KEY,
    folder_id     uuid         NOT NULL CONSTRAINT fk_report_folder_shares_folder REFERENCES latam_v3.report_folders (id) ON DELETE CASCADE,
    subject_type  varchar(20)  NOT NULL CONSTRAINT ck_report_folder_shares_type CHECK (subject_type IN ('APP_USERS', 'TEAM', 'USER')),
    team_id       uuid         NULL CONSTRAINT fk_report_folder_shares_team REFERENCES latam_v3.app_teams (id) ON DELETE CASCADE,
    user_id       uuid         NULL CONSTRAINT fk_report_folder_shares_user REFERENCES latam_v3.app_auth_users (id) ON DELETE CASCADE,
    access        varchar(10)  NOT NULL DEFAULT 'VIEW' CONSTRAINT ck_report_folder_shares_access CHECK (access IN ('VIEW', 'EDIT')),
    CONSTRAINT ck_report_folder_shares_subject CHECK (
        (subject_type = 'APP_USERS' AND team_id IS NULL AND user_id IS NULL)
        OR (subject_type = 'TEAM' AND team_id IS NOT NULL AND user_id IS NULL)
        OR (subject_type = 'USER' AND user_id IS NOT NULL AND team_id IS NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_folder_shares
    ON latam_v3.report_folder_shares (folder_id, subject_type, coalesce(team_id, user_id, '00000000-0000-0000-0000-000000000000'::uuid));

-- A report may live in a folder (the folder's shares decide who sees / edits it). NULL = the old rules (private / is_public).
ALTER TABLE latam_v3.reports ADD COLUMN IF NOT EXISTS folder_id uuid NULL;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_reports_folder' AND conrelid = 'latam_v3.reports'::regclass) THEN
        ALTER TABLE latam_v3.reports ADD CONSTRAINT fk_reports_folder
            FOREIGN KEY (folder_id) REFERENCES latam_v3.report_folders (id) ON DELETE SET NULL;
    END IF;
END $$;
CREATE INDEX IF NOT EXISTS ix_reports_folder ON latam_v3.reports (folder_id);
