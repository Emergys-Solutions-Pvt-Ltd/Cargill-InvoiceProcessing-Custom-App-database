-- GENERATED from tools/templates/functions/usp_{{S}}_attachment_add.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- rospbu attachment functions - ROSPBU invoice files (latam_v3.invoice_attachments, one table for all apps: rows of this app have app_code = 'rospbu')
--   usp_attachment_add              register a stored file on an invoice (optionally the primary PDF)
--   usp_attachment_get_by_id        metadata for the signed file download
--   usp_attachment_list_by_provider keyset page of attachments stored with one provider (S3 migration)
--   usp_attachment_set_storage      repoint an attachment after its file was copied
--   usp_attachment_storage_context  application code of an invoice (storage folder), no row = not found
-- Results use latam_v3.udt_attachment_result (application_code = rospbu).
-- =====================================================================

-- Errors: CA404 invoice not found
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_attachment_add(
    p_invoice_code      text,
    p_file_name         text,
    p_title             text,
    p_category          text,
    p_mime_type         text,
    p_size_bytes        bigint,
    p_storage_path      text,
    p_is_primary        boolean DEFAULT false,
    p_storage_provider  text DEFAULT 'local',
    p_storage_bucket    text DEFAULT NULL,
    p_content_sha256    text DEFAULT NULL,
    p_storage_etag      text DEFAULT NULL
)
RETURNS latam_v3.udt_attachment_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id    uuid;
    v_app_code      text;
    v_result        latam_v3.udt_attachment_result;
BEGIN
    SELECT i.id, a.code INTO v_invoice_id, v_app_code
    FROM latam_v3.rospbu_invoices i
    JOIN latam_v3.app_modules m  ON m.id = i.module_id
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE i.invoice_code = p_invoice_code;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    IF p_is_primary THEN
        UPDATE latam_v3.invoice_attachments SET is_primary = false
        WHERE app_code = 'rospbu' AND invoice_id = v_invoice_id AND is_primary;
    END IF;

    INSERT INTO latam_v3.invoice_attachments
        (app_code, invoice_id, file_name, title, category, mime_type, size_bytes, storage_path, is_primary,
         storage_provider, storage_bucket, content_sha256, storage_etag)
    VALUES
        ('rospbu', v_invoice_id, p_file_name, nullif(btrim(p_title), ''), coalesce(nullif(btrim(p_category), ''), 'Uploaded Document'),
         coalesce(p_mime_type, 'application/pdf'), p_size_bytes, p_storage_path, coalesce(p_is_primary, false),
         coalesce(p_storage_provider, 'local'), p_storage_bucket, p_content_sha256, left(p_storage_etag, 200))
    RETURNING id, invoice_id, file_name, title, category, mime_type, size_bytes, storage_path, is_primary, uploaded_at, v_app_code,
              storage_provider, storage_bucket, content_sha256
    INTO v_result;

    RETURN v_result;
END;
$$;

