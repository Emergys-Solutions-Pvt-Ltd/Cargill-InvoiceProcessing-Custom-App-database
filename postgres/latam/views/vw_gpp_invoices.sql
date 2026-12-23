-- =====================================================================
-- latam.vw_gpp_invoices - the former app table gpp_invoices (replaced by the sheet tables on 2026-12-23) (same columns, types, order) over latam.gp_invoice + gp_invoice_app.
-- Last column sf_id = the Salesforce Id. LEFT JOIN: a sheet row without companion row still shows (id NULL until the backfill).
-- Writes: INSTEAD OF trigger latam.ufn_vw_gpp_invoices_write.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_gpp_invoices AS
SELECT
    a.id AS id,
    s.name::varchar(60) AS invoice_code,
    a.module_id AS module_id,
    latam.ufn_lf_text_uuid(s.bmcrf_cuit__c) AS vendor_id,
    latam.ufn_lf_ref_id('station', s.bmcrf_country_station__c) AS station_id,
    NULL::varchar(30) AS invoice_1a,
    NULL::varchar(30) AS invoice_2a,
    s.bmcrf_1_invoice_number__c::varchar(20) AS first_invoice_number,
    s.bmcrf_2_invoice_number__c::varchar(20) AS second_invoice_number,
    latam.ufn_lf_try_date(s.bmcrf_invoice_date__c) AS invoice_date,
    NULL::integer AS expiry_days,
    NULL::timestamptz(0) AS invoice_expiry_date,
    coalesce(NULL::boolean, false) AS support_team,
    NULL::varchar(30) AS pre_settlement_number,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_credit_note__c), false) AS credit_note,
    coalesce(s.bmcrf_invoice_currency__c::char(3), 'ARS'::bpchar) AS currency_code,
    latam.ufn_lf_try_numeric(s.bmcrf_invoice_total__c)::numeric(18,2) AS amount,
    NULL::numeric(18,2) AS invoice_subtotal,
    NULL::numeric(18,2) AS invoice_subtotal_with_tax,
    coalesce(coalesce(s.bmcrf_status__c, 'Pending')::varchar(60), 'Pending'::character varying) AS status,
    latam.ufn_lf_try_date(s.bmcrf_reception_date_time__c) AS reception_date,
    latam.ufn_lf_try_ts(s.bmcrf_email_reception_date__c)::timestamptz(0) AS email_reception_date,
    latam.ufn_lf_ref_id('process', s.bmcrf_change_process__c) AS process_id,
    latam.ufn_lf_ref_id('city', s.bmcrf_origin__c) AS origin_city_id,
    latam.ufn_lf_ref_id('city', s.bmcrf_destination__c) AS destination_city_id,
    a.team_id AS team_id,
    a.assigned_user_id AS assigned_user_id,
    coalesce(latam.ufn_lf_try_numeric(s.bmcrf_claim_number__c)::numeric(18,2), 0) AS claim_number,
    s.bmcrf_additional_info__c::varchar(1000) AS additional_info,
    s.id_filenet__c::varchar(60) AS filenet_id,
    s.bmc_1_and_2_invoice_number_cancel__c::varchar(50) AS invoice_1a_2a_cancel,
    s.bmcrf_1_invoice_number_cancel__c::varchar(5) AS first_invoice_number_cancel,
    s.bmcrf_2_invoice_number_cancel__c::varchar(8) AS second_invoice_number_cancel,
    s.bmcrf_ab_number__c::varchar(255) AS ab_number,
    latam.ufn_lf_try_numeric(s.bmcrf_accounting_register__c)::numeric(18,0) AS accounting_register,
    s.bmcrf_code_of_imputation__c::varchar(255) AS code_of_imputation,
    s.bmcrf_code_of_imputation_str__c::varchar(255) AS code_of_imputation_str,
    s.bmcrf_computation__c::text AS gp_code_of_imputation,
    latam.ufn_lf_try_numeric(s.bmcrf_cost_center__c)::numeric(18,0) AS cost_center,
    s.bmcrf_jde_number__c::varchar(20) AS jde_number,
    s.bmcrf_nro_de_o6__c::varchar(255) AS nro_de_o6,
    s.bmcrf_po_number__c::varchar(255) AS po_number,
    s.bmcrf_ce_number__c::varchar(255) AS x1_number,
    s.ownerid::text AS owner_legacy_id,
    s.bmcrf_user__c::text AS user_legacy_id,
    s.bmcrf_cuit__c::text AS ros_cuit_legacy_id,
    s.bmcrf_aprobacion_ajuste__c::varchar(100) AS adjustment_approval,
    s.bmcrf_branch_plant__c::varchar(100) AS branch_plant,
    s.bmcrf_center__c::varchar(100) AS center,
    s.bmcrf_code_type__c::varchar(100) AS code_type,
    s.bmcrf_drei__c::varchar(100) AS drei,
    s.bmcrf_doc_ajuste__c::varchar(100) AS adjustment_doc,
    s.bmcrf_inst_payment__c::varchar(100) AS installment_payment,
    s.bmcrf_invoice_type__c::varchar(100) AS invoice_type,
    s.bmcrf_order_tyoe__c::varchar(100) AS order_type,
    s.bmcrf_pending_reason__c::varchar(100) AS pending_reason,
    s.bmcrf_reject_reason__c::varchar(100) AS reject_reason,
    s.bmcrf_subprocess__c::varchar(100) AS sub_process,
    s.bmcrf_producto__c::varchar(100) AS producto,
    s.bmcrf_code_area__c::text AS area,
    s.bmcrf_cbs_observation__c::text AS cbs_observation,
    s.bmcrf_computation_formula__c::text AS computation_formula,
    s.bmcrf_code_expense_type__c::text AS expense_type,
    s.bmcrf_code_description__c::text AS description,
    s.bmcrf_admin_observation__c::varchar(255) AS admin_observation,
    s.bmcrf_approval_observation__c::varchar(255) AS approval_observation,
    s.bmcrf_attachmentname_before_change__c::varchar(255) AS attachment_name_before_change,
    s.bmcrf_credit_note_comments__c::varchar(255) AS credit_note_comments,
    s.bmcrf_distribution_type__c::varchar(255) AS distribution_type,
    s.bmcrf_notes__c::varchar(255) AS notes,
    s.bmcrf_observation__c::varchar(255) AS observation,
    s.bmcrf_reject_observation__c::varchar(255) AS reject_observation,
    s.bmcrf_clientemail__c::varchar(255) AS client_email,
    latam.ufn_lf_try_ts(s.bmcrf_admin_approved_date__c)::timestamptz(0) AS admin_approved_date,
    latam.ufn_lf_try_ts(s.bmcrf_approval_date__c)::timestamptz(0) AS approval_date,
    latam.ufn_lf_try_date(s.bmcrf_cae_expiration_date__c) AS cae_expiration_date,
    latam.ufn_lf_try_ts(s.bmcrf_processed_date__c)::timestamptz(0) AS processed_date,
    latam.ufn_lf_try_ts(s.bmcrf_rejection_date__c)::timestamptz(0) AS rejection_date,
    latam.ufn_lf_try_date(s.bmcrf_due_date_invoice__c) AS due_date_invoice,
    latam.ufn_lf_try_numeric(s.bmcrf_cae_number__c)::numeric(15,0) AS cae_number,
    latam.ufn_lf_try_numeric(s.bmcrf_exchange_rate__c)::numeric(16,2) AS exchange_rate,
    latam.ufn_lf_try_numeric(s.bmcrf_payment_terms__c)::numeric(16,2) AS payment_term,
    latam.ufn_lf_try_numeric(s.bmcrf_cantidad__c)::numeric(18,0) AS cantidad,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_boortmal_invoice__c), false) AS is_boortmal_invoice,
    coalesce(latam.ufn_lf_try_bool(s.bu_employee_approver_done__c), false) AS bu_employee_approver_done,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_distribution__c), false) AS is_distribution,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_downloaded_invoice__c), false) AS is_downloaded_invoice,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_have_po__c), false) AS has_po,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_high_priority__c), false) AS is_high_priority,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_invoice_paid__c), false) AS is_invoice_paid,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_need_approval__c), false) AS need_approval,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_po_attached__c), false) AS po_attached,
    coalesce(latam.ufn_lf_try_bool(s.bmcrf_gp_vipcontroldone__c), false) AS vip_control_done,
    a.created_by AS created_by,
    a.updated_by AS updated_by,
    latam.ufn_lf_try_ts(s.createddate)::timestamptz(0) AS created_at,
    latam.ufn_lf_try_ts(s.lastmodifieddate)::timestamptz(0) AS updated_at,
    coalesce(a.row_version, 1) AS row_version,
    a.stage AS stage,
    s.id::text AS sf_id
FROM latam.gp_invoice s
LEFT JOIN latam.gp_invoice_app a ON a.sf_id = s.id;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN id SET DEFAULT gen_random_uuid();
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN support_team SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN credit_note SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN currency_code SET DEFAULT 'ARS'::bpchar;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN status SET DEFAULT 'Pending'::character varying;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN claim_number SET DEFAULT 0;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN is_boortmal_invoice SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN bu_employee_approver_done SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN is_distribution SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN is_downloaded_invoice SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN has_po SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN is_high_priority SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN is_invoice_paid SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN need_approval SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN po_attached SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN vip_control_done SET DEFAULT false;
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN created_at SET DEFAULT now();
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN updated_at SET DEFAULT now();
ALTER VIEW latam.vw_gpp_invoices ALTER COLUMN row_version SET DEFAULT 1;
