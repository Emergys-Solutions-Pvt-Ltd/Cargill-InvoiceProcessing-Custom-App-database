-- =====================================================================
-- "LATAM_V2".udt_vendor_result - one vendor (CUIT record) for the invoice dropdowns (port of app.udt_vendor_result).
-- id is the CUIT row's Salesforce "Id" varchar(18) (was uuid); cuit = "Name" (CUIT ID).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_vendor_result CASCADE;
CREATE TYPE "LATAM_V2".udt_vendor_result AS (
    id         varchar(18),
    legal_name varchar(255),
    cuit       varchar(255)
);
