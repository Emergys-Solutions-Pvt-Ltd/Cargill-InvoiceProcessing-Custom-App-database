-- =====================================================================
-- "LATAM_V2".udt_sjo_code_result - RESPONSE type of usp_sjo_invoice_create_batch: one created invoice code
-- (the LATAM_V2 copy of app.udt_code_result; code widened to varchar(255) = sjo_invoice."Name").
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_code_result CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_code_result AS (
    code    varchar(255)
);
