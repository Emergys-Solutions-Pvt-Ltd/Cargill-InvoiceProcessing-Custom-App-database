-- =====================================================================
-- latam_v3.app_application_teams - which global teams (latam_v3.app_teams) take part in an application's workflow
-- A team row can be shared by several apps (e.g. SJO and ROSPBU "VIP Team"); membership stays per
-- module in latam_v3.app_team_members. Soft delete = is_active false.
-- Depends on: latam_v3.app_applications, latam_v3.app_teams, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_application_teams (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_application_teams PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_application_teams_application REFERENCES latam_v3.app_applications (id),
    team_id         uuid            NOT NULL CONSTRAINT fk_application_teams_team REFERENCES latam_v3.app_teams (id),
    team_type       varchar(20)     NOT NULL DEFAULT 'WORK'
                    CONSTRAINT ck_application_teams_type CHECK (team_type IN ('WORK', 'APPROVER', 'EXCEPTION', 'SUPER_USER', 'READ_ONLY')),
    sort_order      integer         NOT NULL DEFAULT 0,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_application_teams_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_application_teams_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    CONSTRAINT uq_application_teams UNIQUE (application_id, team_id)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
