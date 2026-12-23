-- =====================================================================
-- latam.app_auth_users - platform users (Login, Settings / User Access Management)
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.app_auth_users (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_users PRIMARY KEY,
    username        varchar(150)    NOT NULL,                       -- short login alias, e.g. "admin"
    email           varchar(255)    NOT NULL,
    name            varchar(200)    NOT NULL,
    role            varchar(20)     NOT NULL DEFAULT 'User',
    status          varchar(20)     NOT NULL DEFAULT 'Active',
    auth_provider   varchar(20)     NOT NULL DEFAULT 'LOCAL',
    password_hash   varchar(255)    NULL,                           -- NULL for Azure AD users
    last_login_at   timestamptz(0)  NULL,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT ck_users_role   CHECK (role IN ('Admin', 'User')),
    CONSTRAINT ck_users_status CHECK (status IN ('Active', 'Suspended')),
    CONSTRAINT ck_users_auth   CHECK (auth_provider IN ('LOCAL', 'AD'))
);

-- Case-insensitive uniqueness (emails / usernames are compared with lower())
CREATE UNIQUE INDEX IF NOT EXISTS uq_users_email    ON latam.app_auth_users (lower(email));
CREATE UNIQUE INDEX IF NOT EXISTS uq_users_username ON latam.app_auth_users (lower(username));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
-- Example:
-- ALTER TABLE latam.app_auth_users ADD COLUMN IF NOT EXISTS phone varchar(30) NULL;
-- A user belongs to at most one team (latam.app_teams, Settings > Configuration > Teams).
-- The FK fk_users_team is added in latam/tables/app_teams.sql (latam.app_teams is created after this file).
ALTER TABLE latam.app_auth_users ADD COLUMN IF NOT EXISTS team_id uuid NULL;
CREATE INDEX IF NOT EXISTS ix_users_team ON latam.app_auth_users (team_id);
-- UI preferences of the user, one JSON object (changed by latam.usp_user_preferences_update; same shape as
-- feature/database-devops-pgschema): { "language": "en" | "es", "defaultViews": { "<app module slug>": "<view id>" } }
ALTER TABLE latam.app_auth_users ADD COLUMN IF NOT EXISTS preferences jsonb NOT NULL DEFAULT '{}'::jsonb;
DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_users_preferences' AND conrelid = 'latam.app_auth_users'::regclass) THEN
        ALTER TABLE latam.app_auth_users ADD CONSTRAINT ck_users_preferences CHECK (jsonb_typeof(preferences) = 'object');
    END IF;
END $$;

-- ---- UPGRADES: Salesforce user id + language (user decision 2026-12-22, H-OR-DB-013 answer 7) ----
-- The Salesforce user id resolves Salesforce user lookups on loaded invoices (owner, assigned user, created by ...); language = the user's language.
ALTER TABLE latam.app_auth_users ADD COLUMN IF NOT EXISTS sf_user_id varchar(18) NULL;
ALTER TABLE latam.app_auth_users ADD COLUMN IF NOT EXISTS language varchar(10) NULL;
-- uq_ prefix as the existing user indexes (uq_users_email); uq_ vs ux_ is still open in DECISIONS.md "To confirm"
CREATE UNIQUE INDEX IF NOT EXISTS uq_users_sf_user_id ON latam.app_auth_users (sf_user_id) WHERE sf_user_id IS NOT NULL;