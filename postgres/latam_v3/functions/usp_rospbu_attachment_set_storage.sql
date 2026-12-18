-- GENERATED from tools/templates/functions/usp_{{S}}_attachment_set_storage.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- Only moves a row that is still where the caller expects it, so concurrent / repeated migrations
-- cannot overwrite each other. Response: rows_affected 0 = already moved or not found.
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_attachment_set_storage(
    p_attachment_id     uuid,
    p_expected_provider text,
    p_storage_provider  text,
    p_storage_bucket    text,
    p_storage_path      text,
    p_content_sha256    text DEFAULT NULL,
    p_storage_etag      text DEFAULT NULL
)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    UPDATE latam_v3.invoice_attachments SET
        storage_provider = p_storage_provider,
        storage_bucket   = p_storage_bucket,
        storage_path     = p_storage_path,
        content_sha256   = coalesce(p_content_sha256, content_sha256),
        storage_etag     = left(p_storage_etag, 200)
    WHERE app_code = 'rospbu' AND id = p_attachment_id AND storage_provider = p_expected_provider;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;

