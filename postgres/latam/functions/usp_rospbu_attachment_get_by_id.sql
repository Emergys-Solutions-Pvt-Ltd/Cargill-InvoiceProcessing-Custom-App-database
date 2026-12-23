-- Formerly generated from per-app templates (retired 2026-12-23); adapted for the Salesforce sheet tables; edit this file directly.
CREATE OR REPLACE FUNCTION latam.usp_rospbu_attachment_get_by_id(p_attachment_id uuid)
RETURNS SETOF latam.udt_attachment_result
LANGUAGE sql
STABLE
AS $$
    SELECT att.id, att.invoice_id, att.file_name, att.title, att.category, att.mime_type, att.size_bytes,
           att.storage_path, att.is_primary, att.uploaded_at, 'rospbu'::varchar,
           att.storage_provider, att.storage_bucket, att.content_sha256
    FROM latam.invoice_attachments att
    WHERE att.id = p_attachment_id AND att.app_code = 'rospbu';
$$;

