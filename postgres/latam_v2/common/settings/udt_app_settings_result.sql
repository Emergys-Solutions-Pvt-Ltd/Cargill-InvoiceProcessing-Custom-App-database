-- =====================================================================
-- "LATAM_V2".udt_app_settings_result - settings of one app module (port of app.udt_app_settings_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_app_settings_result CASCADE;
CREATE TYPE "LATAM_V2".udt_app_settings_result AS (
    module_id            uuid,
    enable_notifications boolean,
    max_invoices_limit   integer,
    updated_at           timestamp(0) with time zone
);
