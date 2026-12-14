-- =====================================================================
-- "LATAM_V2".udt_master_data_entity_result - one Settings > Configuration list (port of app.udt_master_data_entity_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_master_data_entity_result CASCADE;
CREATE TYPE "LATAM_V2".udt_master_data_entity_result AS (
    entity        varchar(40),
    label         varchar(60),
    parent_entity varchar(40),
    code_required boolean,
    has_color     boolean,
    sort_order    integer
);
