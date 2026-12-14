-- =====================================================================
-- "LATAM_V2".udt_rospbu_invoice_list_result - RESPONSE type of usp_rospbu_invoice_list:
-- invoice = jsonb of "LATAM_V2".udt_invoice_result + paging columns (same as old rospbu.udt_invoice_list_result).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_rospbu_invoice_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_rospbu_invoice_list_result AS (
    invoice      jsonb,
    total_items  integer,
    total_pages  integer,
    page         integer,
    page_size    integer
);
