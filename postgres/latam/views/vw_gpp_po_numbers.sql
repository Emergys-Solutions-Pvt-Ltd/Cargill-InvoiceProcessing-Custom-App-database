-- =====================================================================
-- latam.vw_gpp_po_numbers - the former app table gpp_po_numbers (replaced by the sheet tables on 2026-12-23) over the Salesforce sheet latam.gp_po_number
-- (id = a uuid made from the Salesforce Id; invoice_id = the app invoice id of the linked GP invoice). Read-only.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_gpp_po_numbers AS
SELECT
    latam.ufn_lf_text_uuid(s.id) AS id,
    a.id AS invoice_id,
    s.bmcrf_po_number__c::varchar(255) AS po_number,
    latam.ufn_lf_try_numeric(s.bmcrf_po_count__c)::numeric(16,2) AS po_count,
    s.bmcrf_po_status__c::varchar(20) AS po_status,
    NULL::uuid AS created_by,
    NULL::uuid AS updated_by,
    latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) AS created_at,
    latam.ufn_lf_try_ts(s.lastmodifieddate)::timestamptz(0) AS updated_at,
    s.id::text AS sf_id
FROM latam.gp_po_number s
LEFT JOIN latam.gp_invoice_app a ON a.sf_id = s.bmcrf_linkedinvoice__c;

