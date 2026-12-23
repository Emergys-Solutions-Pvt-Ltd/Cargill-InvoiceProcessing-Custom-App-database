-- =====================================================================
-- latam.vw_rospbu_invoices - the former app table rospbu_invoices (replaced by the sheet tables on 2026-12-23) (same columns, types, order) over latam.rospbu_invoice + rospbu_invoice_app.
-- Last column sf_id = the Salesforce Id. LEFT JOIN: a sheet row without companion row still shows (id NULL until the backfill).
-- Writes: INSTEAD OF trigger latam.ufn_vw_rospbu_invoices_write.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_rospbu_invoices AS
SELECT
    a.id AS id,
    s.name::varchar(60) AS invoice_code,
    a.module_id AS module_id,
    latam.ufn_lf_text_uuid(s.rospbu_id_fiscal__c) AS vendor_id,
    NULL::uuid AS station_id,
    NULL::varchar(30) AS invoice_1a,
    NULL::varchar(30) AS invoice_2a,
    s.rospbu_n_de_factura__c::varchar(20) AS first_invoice_number,
    NULL::varchar(20) AS second_invoice_number,
    latam.ufn_lf_try_date(s.rospbu_fecha_de_la_factura__c) AS invoice_date,
    latam.ufn_lf_try_numeric(substring(s.rospbu_expiry_days__c from '^\s*(\d+)'))::integer AS expiry_days,
    latam.ufn_lf_try_ts(s.rospb_fecha_de_vencimiento_de_la_factura__c)::timestamptz(0) AS invoice_expiry_date,
    coalesce(NULL::boolean, false) AS support_team,
    s.rospbu_settlement_number__c::varchar(30) AS pre_settlement_number,
    coalesce(coalesce(s.rospbu_tipo_de_documento__c ILIKE 'Nota de Cr%', false), false) AS credit_note,
    coalesce(s.rospbu_moneda_de_la_factura__c::char(3), 'ARS'::bpchar) AS currency_code,
    latam.ufn_lf_try_numeric(s.rospbu_total_de_la_factura__c)::numeric(18,2) AS amount,
    latam.ufn_lf_try_numeric(s.rospbu_subtotal__c)::numeric(18,2) AS invoice_subtotal,
    latam.ufn_lf_try_numeric(s.rospbu_total_de_la_factura__c)::numeric(18,2) AS invoice_subtotal_with_tax,
    coalesce(coalesce(s.rospbu_estado__c, 'Pending')::varchar(60), 'Pending'::character varying) AS status,
    latam.ufn_lf_try_date(s.rospbu_fecha_de_recibido__c) AS reception_date,
    CASE WHEN s.rospbu_source__c = 'Email' THEN latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) END AS email_reception_date,
    a.process_id AS process_id,
    a.origin_city_id AS origin_city_id,
    a.destination_city_id AS destination_city_id,
    a.team_id AS team_id,
    a.assigned_user_id AS assigned_user_id,
    coalesce(a.claim_number, 0) AS claim_number,
    s.bmcrf_inv_adicional_info__c::varchar(1000) AS additional_info,
    NULL::varchar(60) AS filenet_id,
    latam.ufn_lf_ref_id('country', s.rospbu_pais__c) AS country_id,
    latam.ufn_lf_ref_id('bu', s.rospbu_bu__c) AS business_unit_id,
    latam.ufn_lf_ref_id('erp', s.rospbu_erp__c) AS erp_system_id,
    coalesce(s.rospbu_withholding__c::varchar(50), 'No aplica'::character varying) AS retencion,
    s.bmcrf_inv_codigo_imputaci_n__c::varchar(255) AS codigo_imputacion,
    s.bmcrf_inv_nro_ar__c::varchar(50) AS nro_ar,
    latam.ufn_lf_try_numeric(s.bmcrf_inv_cantidad__c)::numeric(18,2) AS cantidad,
    s.bmcrf_inv_producto__c::varchar(255) AS producto,
    s.bmcrf_inv_np__c::varchar(4000) AS np,
    s.bmcrf_inv_n_de_remito__c::varchar(50) AS nro_remito,
    s.bmcrf_inv_filial__c::varchar(100) AS filial,
    s.bmcrf_inv_n_mero_de_documento__c::varchar(50) AS numero_documento,
    s.rospbu_general_comments__c::varchar(1000) AS general_comment,
    s.centro_emisor__c::varchar(20) AS centro_emisor,
    latam.ufn_lf_try_date(s.fecha_de_vencimiento__c) AS due_date,
    s.bmcrf_inv_n_de_oc__c::varchar(50) AS po_number,
    s.instrumento_de_pago__c::varchar(100) AS instrumento_pago,
    s.timbrado__c::varchar(50) AS timbrado,
    s.bmcrf_inv_bp_number__c::varchar(50) AS bp_number,
    s.bmcrf_inv_n_mero_de_liquidaci_n__c::varchar(50) AS numero_liquidacion,
    s.bmcrf_inv_branch_plant__c::varchar(100) AS branch_plant,
    NULL::varchar(100) AS tipo_operacion,
    a.created_by AS created_by,
    a.updated_by AS updated_by,
    latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) AS created_at,
    latam.ufn_lf_try_ts(s.lastmodifieddate)::timestamptz(0) AS updated_at,
    coalesce(a.row_version, 1) AS row_version,
    coalesce(latam.ufn_lf_try_bool(s.rospbu_urgente__c), false) AS urgent,
    coalesce(latam.ufn_lf_try_bool(s.rospbu_isexception__c), false) AS is_exception,
    coalesce(latam.ufn_lf_try_bool(s.rospbu_is_pending_exception__c), false) AS is_pending_exception,
    coalesce(latam.ufn_lf_try_bool(s.rospbu_contiene_iva__c), false) AS contains_vat,
    coalesce(latam.ufn_lf_try_bool(s.rospbu_anticipo__c), false) AS advance_payment,
    a.coding_user_id AS coding_user_id,
    latam.ufn_lf_user_id(s.rospbu_usuario_bu__c) AS bu_user_id,
    latam.ufn_lf_user_id(s.rospbu_user__c) AS user_id,
    latam.ufn_lf_user_id(s.rospbu_approver__c) AS approver_id,
    s.rospbu_a_b_number__c::varchar(255) AS ab_number,
    s.rospbu_cuit_ab_number__c::varchar(255) AS cuit_ab_number,
    s.rospbu_client_email__c::varchar(255) AS client_email,
    s.rospbu_email_subject__c::varchar(255) AS email_subject,
    s.rospbu_empresa_receptora__c::varchar(255) AS receiving_company,
    s.rospbu_id_solicitud_de_servicio__c::varchar(255) AS service_request_id,
    s.bmcrf_cuenta_contable__c::varchar(255) AS accounting_account,
    s.rospbu_cod_autorizacion__c::varchar(255) AS authorization_code,
    s.rospbu_cod_control__c::varchar(255) AS control_code,
    s.rospbu_number_anticipo__c::varchar(255) AS advance_number,
    latam.ufn_lf_try_numeric(s.rospbu_importe_valor_exento__c)::numeric(18,2) AS exempt_amount,
    latam.ufn_lf_try_numeric(s.rospbu_importe_valor_descuento__c)::numeric(18,2) AS discount_amount,
    s.rospbu_exception_comment__c::text AS exception_comment,
    s.rospbu_pending_exception_comment__c::text AS pending_exception_comment,
    s.rospbu_approver_comments__c::text AS approver_comments,
    s.rospbu_reject_reason__c::text AS reject_reason,
    s.rospbu_tipo_de_registro__c::varchar(100) AS record_type,
    s.rospbu_categoria_excepcion__c::varchar(100) AS exception_category,
    s.rospbu_categoria_rechazo__c::varchar(100) AS rejection_category,
    s.rospbu_tipo_de_documento__c::varchar(100) AS document_type,
    s.rospbu_subproceso__c::varchar(100) AS sub_process,
    coalesce(a.flow_turn_down, false) AS flow_turn_down,
    latam.ufn_lf_try_numeric(s.rospbu_n_de_of__c)::numeric(18,0) AS of_number,
    latam.ufn_lf_user_id(s.rospbu_of_approver1__c) AS of_approver_1_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver2__c) AS of_approver_2_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver3__c) AS of_approver_3_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver4__c) AS of_approver_4_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver5__c) AS of_approver_5_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver6__c) AS of_approver_6_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver7__c) AS of_approver_7_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver8__c) AS of_approver_8_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver9__c) AS of_approver_9_id,
    latam.ufn_lf_user_id(s.rospbu_of_approver10__c) AS of_approver_10_id,
    s.rospbu_benef_alternativo__c::varchar(100) AS benef_alternativo,
    s.rospbu_benef_alternativo_name__c::text AS benef_alternativo_name,
    latam.ufn_lf_try_numeric(s.rospbu_plazo_de_pago_cuit__c)::numeric(18,0) AS payment_term,
    s.id::text AS sf_id
FROM latam.rospbu_invoice s
LEFT JOIN latam.rospbu_invoice_app a ON a.sf_id = s.id;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN id SET DEFAULT gen_random_uuid();
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN support_team SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN credit_note SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN currency_code SET DEFAULT 'ARS'::bpchar;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN status SET DEFAULT 'Pending'::character varying;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN claim_number SET DEFAULT 0;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN retencion SET DEFAULT 'No aplica'::character varying;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN created_at SET DEFAULT now();
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN updated_at SET DEFAULT now();
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN row_version SET DEFAULT 1;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN urgent SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN is_exception SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN is_pending_exception SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN contains_vat SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN advance_payment SET DEFAULT false;
ALTER VIEW latam.vw_rospbu_invoices ALTER COLUMN flow_turn_down SET DEFAULT false;
