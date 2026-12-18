-- GENERATED from tools/templates/functions/usp_{{S}}_attachment_storage_context.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_attachment_storage_context(p_invoice_code text)
RETURNS SETOF latam_v3.udt_code_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(a.code)::latam_v3.udt_code_result
    FROM latam_v3.rospbu_invoices i
    JOIN latam_v3.app_modules m  ON m.id = i.module_id
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE i.invoice_code = p_invoice_code;
$$;
