-- =====================================================================
-- "LATAM_V2".udt_app_module_result - one app module = one application_master row (port of app.udt_app_module_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_app_module_result CASCADE;
CREATE TYPE "LATAM_V2".udt_app_module_result AS (
    module_id        uuid,
    slug             varchar(100),
    name             varchar(255),
    invoice_prefix   varchar(30),
    application_id   uuid,
    application_code varchar(50),
    db_schema        varchar(63)
);
