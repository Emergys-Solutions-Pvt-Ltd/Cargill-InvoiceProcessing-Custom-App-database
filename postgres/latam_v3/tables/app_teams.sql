-- =====================================================================
-- latam_v3.app_teams - team names used on the Admin Configuration screen
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_teams (
    id      uuid DEFAULT gen_random_uuid() CONSTRAINT pk_teams PRIMARY KEY,
    name    varchar(100)    NOT NULL CONSTRAINT uq_teams_name UNIQUE
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
-- Teams (queues) became master data managed under Settings > Configuration
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS code        varchar(30)    NULL;
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS description varchar(500)   NULL;
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS sort_order  integer        NOT NULL DEFAULT 0;
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS is_active   boolean        NOT NULL DEFAULT true;
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS created_at  timestamptz(0) NOT NULL DEFAULT now();
ALTER TABLE latam_v3.app_teams ADD COLUMN IF NOT EXISTS updated_at  timestamptz(0) NOT NULL DEFAULT now();
-- Guarded: once widened, views (vw_invoice_summary) depend on the column and block ALTER TYPE
DO $$
BEGIN
    IF (SELECT character_maximum_length FROM information_schema.columns
        WHERE table_schema = 'latam_v3' AND table_name = 'app_teams' AND column_name = 'name') < 150 THEN
        ALTER TABLE latam_v3.app_teams ALTER COLUMN name TYPE varchar(150);
    END IF;
END $$;
CREATE UNIQUE INDEX IF NOT EXISTS uq_teams_code ON latam_v3.app_teams (lower(code)) WHERE code IS NOT NULL;
-- Settings > Users: a user's single team (latam_v3.app_auth_users.team_id, added in latam_v3/tables/app_auth_users.sql).
-- Teams are only deactivated, never deleted; SET NULL is a safety net.
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'fk_users_team' AND conrelid = 'latam_v3.app_auth_users'::regclass) THEN
        ALTER TABLE latam_v3.app_auth_users
            ADD CONSTRAINT fk_users_team FOREIGN KEY (team_id) REFERENCES latam_v3.app_teams (id) ON DELETE SET NULL;
    END IF;
END $$;
