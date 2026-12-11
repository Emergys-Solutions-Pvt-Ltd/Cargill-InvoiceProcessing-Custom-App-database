-- =====================================================================
-- app.application_teams - which global teams (app.teams) take part in an application's workflow
-- A team row can be shared by several apps (e.g. SJO and ROSPBU "VIP Team"); membership stays per
-- module in app.app_team_members. Soft delete = is_active false.
-- Depends on: app.applications, app.teams, app_auth.users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS app.application_teams (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_application_teams PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_application_teams_application REFERENCES app.applications (id),
    team_id         uuid            NOT NULL CONSTRAINT fk_application_teams_team REFERENCES app.teams (id),
    team_type       varchar(20)     NOT NULL DEFAULT 'WORK'
                    CONSTRAINT ck_application_teams_type CHECK (team_type IN ('WORK', 'APPROVER', 'EXCEPTION', 'SUPER_USER', 'READ_ONLY')),
    sort_order      integer         NOT NULL DEFAULT 0,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_application_teams_created_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_application_teams_updated_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    CONSTRAINT uq_application_teams UNIQUE (application_id, team_id)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
