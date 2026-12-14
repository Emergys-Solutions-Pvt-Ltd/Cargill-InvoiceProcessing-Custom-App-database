-- =====================================================================
-- "LATAM_V2".udt_gp_code_result - RESPONSE type: one created invoice code (usp_gp_invoice_create_batch).
-- Same column as the old app.udt_code_result; code is wider (gp_invoice."Name" is varchar 255).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_gp_code_result CASCADE;
CREATE TYPE "LATAM_V2".udt_gp_code_result AS (
    code    varchar(255)
);
