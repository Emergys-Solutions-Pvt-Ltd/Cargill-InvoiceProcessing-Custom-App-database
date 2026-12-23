-- =====================================================================
-- latam.vw_sjo_invoices - the former app table sjo_invoices (replaced by the sheet tables on 2026-12-23) (same columns, types, order) over latam.sjo_invoice + sjo_invoice_app.
-- Last column sf_id = the Salesforce Id. LEFT JOIN: a sheet row without companion row still shows (id NULL until the backfill).
-- Writes: INSTEAD OF trigger latam.ufn_vw_sjo_invoices_write.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_sjo_invoices AS
SELECT
    a.id AS id,
    s.name::varchar(60) AS invoice_code,
    a.module_id AS module_id,
    latam.ufn_lf_text_uuid(s.sjo_id_fiscal__c) AS vendor_id,
    NULL::uuid AS station_id,
    s.sjo_n_de_factura__c::varchar(30) AS invoice_1a,
    NULL::varchar(30) AS invoice_2a,
    s.sjo_n_de_factura__c::varchar(20) AS first_invoice_number,
    NULL::varchar(20) AS second_invoice_number,
    latam.ufn_lf_try_date(s.sjo_fecha_de_la_factura__c) AS invoice_date,
    latam.ufn_lf_try_numeric(substring(s.sjo_expiry_days__c from '^\s*(\d+)'))::integer AS expiry_days,
    latam.ufn_lf_try_ts(s.sjo_cuit_fecha_de_vencimiento_de_la_fact__c)::timestamptz(0) AS invoice_expiry_date,
    coalesce(NULL::boolean, false) AS support_team,
    s.sjo_settlement_number__c::varchar(30) AS pre_settlement_number,
    coalesce(coalesce(upper(s.sjo_tipo_de_documento__c) = 'NC', false), false) AS credit_note,
    coalesce(s.sjo_moneda_de_la_factura__c::char(3), 'ARS'::bpchar) AS currency_code,
    latam.ufn_lf_try_numeric(s.sjo_total_de_la_factura__c)::numeric(18,2) AS amount,
    latam.ufn_lf_try_numeric(s.sjo_subtotal__c)::numeric(18,2) AS invoice_subtotal,
    latam.ufn_lf_try_numeric(s.sjo_total_de_la_factura__c)::numeric(18,2) AS invoice_subtotal_with_tax,
    coalesce(coalesce(s.sjo_estado__c, 'Pending')::varchar(60), 'Pending'::character varying) AS status,
    latam.ufn_lf_try_date(s.sjo_fecha_de_recibido__c) AS reception_date,
    CASE WHEN s.sjo_source__c = 'Email' THEN latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) END AS email_reception_date,
    latam.ufn_lf_ref_id('process', s.sjo_subproceso__c) AS process_id,
    a.origin_city_id AS origin_city_id,
    a.destination_city_id AS destination_city_id,
    a.team_id AS team_id,
    a.assigned_user_id AS assigned_user_id,
    coalesce(a.claim_number, 0) AS claim_number,
    s.sjo_general_comments__c::varchar(1000) AS additional_info,
    NULL::varchar(60) AS filenet_id,
    latam.ufn_lf_ref_id('country', s.sjo_pais__c) AS country_id,
    latam.ufn_lf_ref_id('bu', s.sjo_bu__c) AS business_unit_id,
    latam.ufn_lf_ref_id('erp', s.sjo_erp__c) AS erp_system_id,
    coalesce((SELECT c.name FROM latam.sjo_cuit c WHERE c.id = s.sjo_id_fiscal__c), s.sjo_id_fiscal__c)::varchar(30) AS id_fiscal,
    s.sjo_a_b_number__c::varchar(30) AS ab_number,
    s.sjo_a_b_name__c::varchar(255) AS ab_name,
    coalesce(a.flow_turn_down, false) AS flow_turn_down,
    coalesce(latam.ufn_lf_try_bool(s.sjo_urgente__c), false) AS critical_vendor,
    coalesce(latam.ufn_lf_try_bool(s.sjo_urgent_invoice__c), false) AS urgent_invoice,
    a.created_by AS created_by,
    a.updated_by AS updated_by,
    latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) AS created_at,
    latam.ufn_lf_try_ts(s.lastmodifieddate)::timestamptz(0) AS updated_at,
    coalesce(a.row_version, 1) AS row_version,
    s.sjo_tipo_de_registro__c::varchar(100) AS record_type,
    s.sjo_po_number__c::text AS po_number,
    latam.ufn_lf_try_numeric(s.sjo_n_de_of__c)::numeric(18,0) AS of_number,
    NULL::date AS cuit_due_date,
    s.sjo_n_de_documento__c::varchar(50) AS numero_documento,
    NULL::varchar(1000) AS general_comment,
    latam.ufn_lf_user_id(s.sjo_usuario_bulkp__c) AS bu_user_id,
    s.sjo_exception_comment__c::text AS exception_comment,
    s.sjo_categoria_excepcion__c::varchar(100) AS exception_category,
    s.pending_exception_comment__c::text AS pending_exception_comment,
    s.sjo_carpeta_de_onbase__c::varchar(255) AS onbase_folder,
    s.sjo_subproceso__c::varchar(100) AS sub_process,
    s.sjo_categoria_rechazo__c::varchar(100) AS rejection_category,
    s.sjo_inst_pago__c::varchar(255) AS payment_instrument_cuit,
    a.coding_user_id AS coding_user_id,
    coalesce(latam.ufn_lf_try_bool(s.sjo_coding_completed__c), false) AS coding_completed,
    s.sjo_reject_reason__c::text AS reject_reason,
    s.sjo_rfc_receptor__c::varchar(255) AS rfc_receptor,
    s.sjo_client_email__c::varchar(255) AS client_email,
    s.sjo_instruction__c::varchar(100) AS instruction,
    latam.ufn_lf_user_id(s.sjo_user__c) AS user_id,
    latam.ufn_lf_user_id(s.sjo_approver__c) AS approver_id,
    s.sjo_tipo_de_documento__c::varchar(100) AS document_type,
    s.sjo_folio__c::varchar(255) AS folio,
    s.sjo_approver_comments__c::text AS approver_comments,
    s.sjo_empresa_receptora__c::varchar(255) AS receiving_company,
    latam.ufn_lf_try_numeric(s.sjo_forma_de_pago__c)::numeric(18,2) AS payment_form,
    s.sjo_metodo_de_pago__c::varchar(255) AS payment_method,
    s.sjo_status_ap__c::varchar(255) AS status_ap,
    s.sjo_json_request_body__c::text AS json_request_body,
    latam.ufn_lf_user_id(s.sjo_of_approver1__c) AS of_approver_id,
    latam.ufn_lf_try_numeric(s.sjo_plazo_de_pago_cuit__c)::numeric(18,2) AS payment_term_cuit,
    latam.ufn_lf_try_numeric(s.sjo_plazo_de_pago__c)::numeric(18,2) AS payment_term,
    coalesce(latam.ufn_lf_try_bool(s.sjo_po_completed__c), false) AS po_completed,
    coalesce(latam.ufn_lf_try_bool(s.sjo_is_pending_exception__c), false) AS is_pending_exception,
    s.sjo_inst_de_pago__c::varchar(255) AS payment_instrument,
    s.id::text AS sf_id
FROM latam.sjo_invoice s
LEFT JOIN latam.sjo_invoice_app a ON a.sf_id = s.id;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN id SET DEFAULT gen_random_uuid();
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN support_team SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN credit_note SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN currency_code SET DEFAULT 'ARS'::bpchar;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN status SET DEFAULT 'Pending'::character varying;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN claim_number SET DEFAULT 0;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN flow_turn_down SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN critical_vendor SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN urgent_invoice SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN created_at SET DEFAULT now();
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN updated_at SET DEFAULT now();
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN row_version SET DEFAULT 1;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN coding_completed SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN po_completed SET DEFAULT false;
ALTER VIEW latam.vw_sjo_invoices ALTER COLUMN is_pending_exception SET DEFAULT false;
