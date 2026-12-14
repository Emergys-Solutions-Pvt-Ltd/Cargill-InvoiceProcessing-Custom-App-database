-- =====================================================================
-- "LATAM_V2".udt_user_login_result - user row for sign-in (port of app_auth.udt_user_login_result);
-- password_hash is always NULL (LATAM_V2 has no password column: password sign-in is not implemented yet).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_user_login_result CASCADE;
CREATE TYPE "LATAM_V2".udt_user_login_result AS (
    id            uuid,
    username      varchar(255),
    name          varchar(255),
    email         varchar(255),
    role          varchar(20),
    status        varchar(20),
    auth_provider varchar(20),
    assigned_apps text,
    password_hash varchar(255)
);
