-- GENERATED from tools/templates/functions/usp_{{S}}_integration_invoices_without_attachment.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam.usp_rospbu_integration_invoices_without_attachment - sync worker: which of the given ROSPBU
-- invoices still have no attachment, so the source document (e.g. the OnBase PDF) must be attached.
-- Request:  p_invoice_codes (invoice ids of one processed page)
-- Response: SETOF latam.udt_code_result - the codes without any attachment
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_rospbu_integration_invoices_without_attachment(p_invoice_codes text[])
RETURNS SETOF latam.udt_code_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(i.invoice_code)::latam.udt_code_result
    FROM latam.rospbu_invoices i
    WHERE i.invoice_code = ANY (coalesce(p_invoice_codes, ARRAY[]::text[]))
      AND NOT EXISTS (SELECT 1 FROM latam.invoice_attachments a WHERE a.app_code = 'rospbu' AND a.invoice_id = i.id);
$$;
