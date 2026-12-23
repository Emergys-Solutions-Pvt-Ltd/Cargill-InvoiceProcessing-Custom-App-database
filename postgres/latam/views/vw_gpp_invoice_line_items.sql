-- =====================================================================
-- latam.vw_gpp_invoice_line_items - the former app table gpp_invoice_line_items (replaced by the sheet tables on 2026-12-23). GP has no line items in Salesforce: always empty (user decision 2026-12-22). Read-only.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_gpp_invoice_line_items AS
SELECT
    NULL::uuid AS id, NULL::uuid AS invoice_id, NULL::integer AS line_no, NULL::varchar(50) AS code, NULL::varchar(500) AS description,
    NULL::numeric(18,3) AS quantity, NULL::varchar(30) AS unit_of_measure, NULL::numeric(18,2) AS unit_price, NULL::numeric(18,2) AS discount,
    NULL::numeric(18,2) AS subtotal, NULL::numeric(5,2) AS vat_rate, NULL::numeric(18,2) AS subtotal_with_vat
WHERE false;
