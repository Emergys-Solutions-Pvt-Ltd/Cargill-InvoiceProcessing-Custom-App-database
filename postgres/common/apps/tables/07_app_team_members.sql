-- =====================================================================
-- latam_v3.app_team_members - team access list per module (Admin Configuration)
-- Depends on: latam_v3.app_modules, latam_v3.app_teams, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_team_members (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_app_team_members PRIMARY KEY,
    module_id   uuid         NOT NULL CONSTRAINT fk_team_members_module REFERENCES latam_v3.app_modules (id) ON DELETE CASCADE,
    team_id     uuid         NOT NULL CONSTRAINT fk_team_members_team   REFERENCES latam_v3.app_teams (id),
    user_id     uuid         NULL     CONSTRAINT fk_team_members_user   REFERENCES latam_v3.app_auth_users (id),
    name        varchar(200)    NOT NULL,
    email       varchar(255)    NOT NULL,
    alias       varchar(100)    NOT NULL,
    created_at  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_team_members ON latam_v3.app_team_members (module_id, lower(email));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- 2026-12-11 (H-OR-DB-002, decided by the user): a user may be in several teams of one application.
-- Unique was (module, e-mail); now (module, team, e-mail). Re-creates uq_team_members only while it is the old one-team index.
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'latam_v3' AND indexname = 'uq_team_members'
               AND indexdef NOT LIKE '%team_id%') THEN
        DROP INDEX latam_v3.uq_team_members;
        CREATE UNIQUE INDEX uq_team_members ON latam_v3.app_team_members (module_id, team_id, lower(email));
    END IF;
END $$;
