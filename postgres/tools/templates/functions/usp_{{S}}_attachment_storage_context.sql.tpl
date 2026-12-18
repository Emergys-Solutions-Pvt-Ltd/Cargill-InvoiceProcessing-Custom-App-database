CREATE OR REPLACE FUNCTION latam_v3.usp_{{S}}_attachment_storage_context(p_invoice_code text)
RETURNS SETOF latam_v3.udt_code_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(a.code)::latam_v3.udt_code_result
    FROM latam_v3.{{T}} i
    JOIN latam_v3.app_modules m  ON m.id = i.module_id
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE i.invoice_code = p_invoice_code;
$$;
