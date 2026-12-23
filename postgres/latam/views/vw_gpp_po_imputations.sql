-- =====================================================================
-- latam.vw_gpp_po_imputations - the former app table gpp_po_imputations (replaced by the sheet tables on 2026-12-23) over the Salesforce sheet latam.gp_po_entry_imputation_table
-- (id = a uuid made from the Salesforce Id; invoice_id = the app invoice id of the linked GP invoice). Read-only.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_gpp_po_imputations AS
SELECT
    latam.ufn_lf_text_uuid(s.id) AS id,
    a.id AS invoice_id,
    s.bmcrf_descripcion__c::varchar(255) AS description,
    s.bmcrf_id_activo__c::varchar(255) AS asset_id,
    latam.ufn_lf_try_numeric(s.bmcrf_importe__c)::numeric(18,2) AS amount,
    s.bmcrf_imputacion__c::varchar(255) AS imputation,
    s.bmcrf_lm_aux__c::varchar(255) AS lm_aux,
    s.bmcrf_observaciones__c::varchar(255) AS observations,
    s.bmcrf_linked_invoices__c::text AS linked_invoices,
    NULL::uuid AS created_by,
    NULL::uuid AS updated_by,
    latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) AS created_at,
    latam.ufn_lf_try_ts(s.lastmodifieddate)::timestamptz(0) AS updated_at,
    s.id::text AS sf_id
FROM latam.gp_po_entry_imputation_table s
LEFT JOIN latam.gp_invoice_app a ON a.sf_id = s.bmcrf_linked_invoice__c;

