-- GENERATED from tools/templates/functions/usp_{{S}}_attachment_list_by_provider.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_attachment_list_by_provider(
    p_storage_provider  text,
    p_after_id          uuid DEFAULT NULL,
    p_limit             integer DEFAULT 100
)
RETURNS SETOF latam_v3.udt_attachment_result
LANGUAGE sql
STABLE
AS $$
    SELECT att.id, att.invoice_id, att.file_name, att.title, att.category, att.mime_type, att.size_bytes,
           att.storage_path, att.is_primary, att.uploaded_at, 'rospbu'::varchar,
           att.storage_provider, att.storage_bucket, att.content_sha256
    FROM latam_v3.invoice_attachments att
    WHERE att.app_code = 'rospbu' AND att.storage_provider = p_storage_provider AND (p_after_id IS NULL OR att.id > p_after_id)
    ORDER BY att.id
    LIMIT least(greatest(coalesce(p_limit, 100), 1), 500);
$$;

