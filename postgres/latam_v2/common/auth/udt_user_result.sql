-- =====================================================================
-- "LATAM_V2".udt_user_result - one app user (port of app_auth.udt_user_result).
-- Columns as before; name / username / email / team_name widened to varchar(255) (application_user / team_master sizes).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_user_result CASCADE;
CREATE TYPE "LATAM_V2".udt_user_result AS (
    id            uuid,
    username      varchar(255),
    name          varchar(255),
    email         varchar(255),
    role          varchar(20),
    status        varchar(20),
    auth_provider varchar(20),
    assigned_apps text,
    team_id       uuid,
    team_name     varchar(255)
);
