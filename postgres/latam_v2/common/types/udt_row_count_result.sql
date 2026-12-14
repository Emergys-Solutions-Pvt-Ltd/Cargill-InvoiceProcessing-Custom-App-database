-- =====================================================================
-- "LATAM_V2".udt_row_count_result - RESPONSE type: outcome of a write that returns no entity
-- (the LATAM_V2 copy of app.udt_row_count_result; the app schema is going away)
-- =====================================================================
-- Created only when missing: shared by GP / SJO / ROSPBU / common functions and types. A DROP ... CASCADE here would
-- silently drop every function returning it (and attributes of types using it) whenever this folder is redeployed alone.
-- To change it: drop it by hand, then redeploy everything (deploy_latam_v2.sql).
DO $$
BEGIN
    IF to_regtype('"LATAM_V2".udt_row_count_result') IS NULL THEN
        CREATE TYPE "LATAM_V2".udt_row_count_result AS (
            rows_affected    integer
        );
    END IF;
END
$$;
