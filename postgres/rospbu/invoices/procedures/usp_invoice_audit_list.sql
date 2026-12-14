-- GENERATED from common/invoices/templates/procedures/usp_invoice_audit_list.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.usp_rospbu_invoice_audit_list - ROSPBU Invoice Details > Audit History
-- Request:  p_invoice_code
-- Response: SETOF latam_v3.udt_invoice_audit_result, newest first (created / updated / deleted events with the
--           changed fields and the acting user; actor_name NULL = system)
-- Errors:   CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_invoice_audit_list(p_invoice_code text)
RETURNS SETOF latam_v3.udt_invoice_audit_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_invoice_id    uuid;
BEGIN
    SELECT id INTO v_invoice_id FROM latam_v3.rospbu_invoices WHERE invoice_code = p_invoice_code;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN QUERY
    SELECT a.id, a.action, a.changes, a.actor_user_id, u.name, a.created_at
      FROM latam_v3.app_invoice_audit_log a
      LEFT JOIN latam_v3.app_auth_users u ON u.id = a.actor_user_id
     WHERE a.app_schema = 'rospbu' AND a.invoice_id = v_invoice_id
     ORDER BY a.event_seq DESC;
END;
$$;
