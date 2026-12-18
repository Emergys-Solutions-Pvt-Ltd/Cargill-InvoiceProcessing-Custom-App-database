-- =====================================================================
-- latam_v3.ufn_invoice_rospbu_details - stored ROSPBU detail values of one invoice as latam_v3.udt_invoice_rospbu_details_result JSON
-- (the catalog / save columns that invoice and ufn_invoice_rospbu_fields do not return; BU / coding / approver / user as {id, name}).
-- NULL when the invoice does not exist. DETAIL only: used by latam_v3.usp_rospbu_invoice_get_by_code (the list stays light).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_invoice_rospbu_details(p_invoice_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
    SELECT to_jsonb(ROW(
               f.document_type, f.sub_process, f.record_type, f.exception_category, f.exception_comment, f.pending_exception_comment,
               f.rejection_category, f.reject_reason, f.approver_comments, f.flow_turn_down, f.urgent, f.is_exception,
               f.is_pending_exception, f.contains_vat, f.advance_payment, f.advance_number, f.authorization_code, f.control_code,
               f.exempt_amount, f.discount_amount, f.accounting_account, f.ab_number, f.cuit_ab_number, f.client_email,
               f.email_subject, f.receiving_company, f.service_request_id,
               f.of_number, f.payment_term, f.benef_alternativo, f.benef_alternativo_name,
               CASE WHEN bu.id IS NULL THEN NULL ELSE jsonb_build_object('id', bu.id, 'name', bu.name) END,
               CASE WHEN cu.id IS NULL THEN NULL ELSE jsonb_build_object('id', cu.id, 'name', cu.name) END,
               CASE WHEN ap.id IS NULL THEN NULL ELSE jsonb_build_object('id', ap.id, 'name', ap.name) END,
               CASE WHEN us.id IS NULL THEN NULL ELSE jsonb_build_object('id', us.id, 'name', us.name) END,
               CASE WHEN o1.id IS NULL THEN NULL ELSE jsonb_build_object('id', o1.id, 'name', o1.name) END,
               CASE WHEN o2.id IS NULL THEN NULL ELSE jsonb_build_object('id', o2.id, 'name', o2.name) END,
               CASE WHEN o3.id IS NULL THEN NULL ELSE jsonb_build_object('id', o3.id, 'name', o3.name) END,
               CASE WHEN o4.id IS NULL THEN NULL ELSE jsonb_build_object('id', o4.id, 'name', o4.name) END,
               CASE WHEN o5.id IS NULL THEN NULL ELSE jsonb_build_object('id', o5.id, 'name', o5.name) END,
               CASE WHEN o6.id IS NULL THEN NULL ELSE jsonb_build_object('id', o6.id, 'name', o6.name) END,
               CASE WHEN o7.id IS NULL THEN NULL ELSE jsonb_build_object('id', o7.id, 'name', o7.name) END,
               CASE WHEN o8.id IS NULL THEN NULL ELSE jsonb_build_object('id', o8.id, 'name', o8.name) END,
               CASE WHEN o9.id IS NULL THEN NULL ELSE jsonb_build_object('id', o9.id, 'name', o9.name) END,
               CASE WHEN o10.id IS NULL THEN NULL ELSE jsonb_build_object('id', o10.id, 'name', o10.name) END
           )::latam_v3.udt_invoice_rospbu_details_result)
    FROM latam_v3.rospbu_invoices f
    LEFT JOIN latam_v3.app_auth_users bu ON bu.id = f.bu_user_id
    LEFT JOIN latam_v3.app_auth_users cu ON cu.id = f.coding_user_id
    LEFT JOIN latam_v3.app_auth_users ap ON ap.id = f.approver_id
    LEFT JOIN latam_v3.app_auth_users us ON us.id = f.user_id
    LEFT JOIN latam_v3.app_auth_users o1 ON o1.id = f.of_approver_1_id
    LEFT JOIN latam_v3.app_auth_users o2 ON o2.id = f.of_approver_2_id
    LEFT JOIN latam_v3.app_auth_users o3 ON o3.id = f.of_approver_3_id
    LEFT JOIN latam_v3.app_auth_users o4 ON o4.id = f.of_approver_4_id
    LEFT JOIN latam_v3.app_auth_users o5 ON o5.id = f.of_approver_5_id
    LEFT JOIN latam_v3.app_auth_users o6 ON o6.id = f.of_approver_6_id
    LEFT JOIN latam_v3.app_auth_users o7 ON o7.id = f.of_approver_7_id
    LEFT JOIN latam_v3.app_auth_users o8 ON o8.id = f.of_approver_8_id
    LEFT JOIN latam_v3.app_auth_users o9 ON o9.id = f.of_approver_9_id
    LEFT JOIN latam_v3.app_auth_users o10 ON o10.id = f.of_approver_10_id
    WHERE f.id = p_invoice_id;
$$;
