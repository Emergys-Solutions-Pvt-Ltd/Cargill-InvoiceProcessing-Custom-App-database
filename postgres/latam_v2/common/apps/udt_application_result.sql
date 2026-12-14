-- =====================================================================
-- "LATAM_V2".udt_application_result - one application tile (port of app.udt_application_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_application_result CASCADE;
CREATE TYPE "LATAM_V2".udt_application_result AS (
    code        varchar(50),
    name        varchar(255),
    description varchar(255)
);
