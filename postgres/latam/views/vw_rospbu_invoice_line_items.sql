-- =====================================================================
-- latam.vw_rospbu_invoice_line_items - the former app table rospbu_invoice_line_items (replaced by the sheet tables on 2026-12-23). Read from the Salesforce coding lines
-- latam.rospbu_code_table (code = GL account, subtotal = amount) (user decision 2026-12-22). Read-only.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_rospbu_invoice_line_items AS
SELECT
    latam.ufn_lf_text_uuid(c.id) AS id,
    a.id AS invoice_id,
    (row_number() OVER (PARTITION BY c.rospbu_linked_invoice__c ORDER BY c.name, c.id))::integer AS line_no,
    c.rospbu_gl_account__c::varchar(50) AS code,
    c.rospbu_description__c::varchar(500) AS description,
    NULL::numeric(18,3) AS quantity,
    NULL::varchar(30) AS unit_of_measure,
    NULL::numeric(18,2) AS unit_price,
    NULL::numeric(18,2) AS discount,
    latam.ufn_lf_try_numeric(c.rospbu_amount__c)::numeric(18,2) AS subtotal,
    NULL::numeric(5,2) AS vat_rate,
    latam.ufn_lf_try_numeric(c.rospbu_amount__c)::numeric(18,2) AS subtotal_with_vat
FROM latam.rospbu_code_table c
JOIN latam.rospbu_invoice_app a ON a.sf_id = c.rospbu_linked_invoice__c;
