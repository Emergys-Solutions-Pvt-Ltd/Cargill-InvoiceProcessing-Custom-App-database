CREATE OR REPLACE FUNCTION latam.usp_{{S}}_attachment_storage_context(p_invoice_code text)
RETURNS SETOF latam.udt_code_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(a.code)::latam.udt_code_result
    FROM latam.{{T}} i
    JOIN latam.app_modules m  ON m.id = i.module_id
    JOIN latam.app_applications a ON a.id = m.application_id
    WHERE i.invoice_code = p_invoice_code;
$$;
