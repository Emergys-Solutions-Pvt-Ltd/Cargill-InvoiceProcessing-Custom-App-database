-- =====================================================================
-- "LATAM_V2".udt_lookups_result - every invoice dropdown source in one row (port of app.udt_lookups_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_lookups_result CASCADE;
CREATE TYPE "LATAM_V2".udt_lookups_result AS (
    vendors  jsonb,
    stations jsonb,
    teams    jsonb,
    statuses jsonb
);
