-- =====================================================================
-- "LATAM_V2".udt_gp_invoice_list_result - RESPONSE type of usp_gp_invoice_list (old gpp.udt_invoice_list_result).
-- invoice = jsonb of "LATAM_V2".udt_invoice_result + paging columns.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_gp_invoice_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_gp_invoice_list_result AS (
    invoice      jsonb,
    total_items  integer,
    total_pages  integer,
    page         integer,
    page_size    integer
);
