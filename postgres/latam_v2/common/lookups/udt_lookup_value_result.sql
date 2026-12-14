-- =====================================================================
-- "LATAM_V2".udt_lookup_value_result - a named dropdown value with its position (port of app.udt_lookup_value_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_lookup_value_result CASCADE;
CREATE TYPE "LATAM_V2".udt_lookup_value_result AS (
    name       varchar(255),
    sort_order integer
);
