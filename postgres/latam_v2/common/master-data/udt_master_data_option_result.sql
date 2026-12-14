-- =====================================================================
-- "LATAM_V2".udt_master_data_option_result - one active Configuration item for dropdowns (port of app.udt_master_data_option_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_master_data_option_result CASCADE;
CREATE TYPE "LATAM_V2".udt_master_data_option_result AS (
    id        uuid,
    code      varchar(255),
    name      varchar(255),
    parent_id uuid,
    color     varchar(20)
);
