-- =====================================================================
-- latam_v3.ufn_invoice_sjo_details - stored SJO detail values of one invoice as latam_v3.udt_invoice_sjo_details_result JSON
-- (document type, comments, categories, OF number, On Base panel, BU / coding / approver / OF approver users as {id, name}).
-- NULL when the invoice does not exist. DETAIL only: used by latam_v3.usp_sjo_invoice_get_by_code (the list stays light).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_invoice_sjo_details(p_invoice_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
    SELECT to_jsonb(ROW(
               f.document_type, f.sub_process, f.of_number, f.general_comment,
               f.exception_category, f.exception_comment, f.pending_exception_comment,
               f.rejection_category, f.reject_reason, f.approver_comments,
               f.numero_documento, f.instruction, f.payment_term, f.payment_instrument, f.cuit_due_date,
               f.rfc_receptor, f.receiving_company, f.folio, f.invoice_subtotal, f.payment_form,
               f.payment_method, f.status_ap, f.onbase_folder,
               CASE WHEN bu.id IS NULL THEN NULL ELSE jsonb_build_object('id', bu.id, 'name', bu.name) END,
               CASE WHEN cu.id IS NULL THEN NULL ELSE jsonb_build_object('id', cu.id, 'name', cu.name) END,
               CASE WHEN ap.id IS NULL THEN NULL ELSE jsonb_build_object('id', ap.id, 'name', ap.name) END,
               CASE WHEN ofa.id IS NULL THEN NULL ELSE jsonb_build_object('id', ofa.id, 'name', ofa.name) END
           )::latam_v3.udt_invoice_sjo_details_result)
    FROM latam_v3.sjo_invoices f
    LEFT JOIN latam_v3.app_auth_users bu  ON bu.id  = f.bu_user_id
    LEFT JOIN latam_v3.app_auth_users cu  ON cu.id  = f.coding_user_id
    LEFT JOIN latam_v3.app_auth_users ap  ON ap.id  = f.approver_id
    LEFT JOIN latam_v3.app_auth_users ofa ON ofa.id = f.of_approver_id
    WHERE f.id = p_invoice_id;
$$;
