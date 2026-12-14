-- =====================================================================
-- "LATAM_V2".udt_rospbu_code_result - RESPONSE type of usp_rospbu_invoice_create_batch:
-- one created invoice code ("Name") per row, in request order (same as old app.udt_code_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_rospbu_code_result CASCADE;
CREATE TYPE "LATAM_V2".udt_rospbu_code_result AS (
    code  varchar(60)
);
