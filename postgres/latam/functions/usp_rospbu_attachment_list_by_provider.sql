-- Formerly generated from per-app templates (retired 2026-12-23); adapted for the Salesforce sheet tables; edit this file directly.
CREATE OR REPLACE FUNCTION latam.usp_rospbu_attachment_list_by_provider(
    p_storage_provider  text,
    p_after_id          uuid DEFAULT NULL,
    p_limit             integer DEFAULT 100
)
RETURNS SETOF latam.udt_attachment_result
LANGUAGE sql
STABLE
AS $$
    SELECT att.id, att.invoice_id, att.file_name, att.title, att.category, att.mime_type, att.size_bytes,
           att.storage_path, att.is_primary, att.uploaded_at, 'rospbu'::varchar,
           att.storage_provider, att.storage_bucket, att.content_sha256
    FROM latam.invoice_attachments att
    WHERE att.app_code = 'rospbu' AND att.storage_provider = p_storage_provider AND (p_after_id IS NULL OR att.id > p_after_id)
    ORDER BY att.id
    LIMIT least(greatest(coalesce(p_limit, 100), 1), 500);
$$;

