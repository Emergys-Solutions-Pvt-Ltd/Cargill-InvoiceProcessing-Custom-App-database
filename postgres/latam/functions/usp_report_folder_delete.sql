-- =====================================================================
-- latam.usp_report_folder_delete - deletes an empty report folder (Admin users only)
-- Request:  p_module_id, p_folder_id, p_user_id
-- Response: latam.udt_row_count_result
-- Errors:   CA404 unknown module / folder, CA409 not an Admin, the folder still has reports
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_report_folder_delete(p_module_id uuid, p_folder_id uuid, p_user_id uuid)
RETURNS latam.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app  uuid;
    v_rows integer;
BEGIN
    SELECT m.application_id INTO v_app FROM latam.app_modules m WHERE m.id = p_module_id;
    IF v_app IS NULL OR NOT EXISTS (SELECT 1 FROM latam.report_folders WHERE id = p_folder_id AND application_id = v_app) THEN
        RAISE EXCEPTION 'Report folder not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM latam.app_auth_users WHERE id = p_user_id AND role = 'Admin') THEN
        RAISE EXCEPTION 'Only Admin users can manage report folders.' USING ERRCODE = 'CA409';
    END IF;
    IF EXISTS (SELECT 1 FROM latam.reports WHERE folder_id = p_folder_id) THEN
        RAISE EXCEPTION 'The folder still has reports. Move or delete them first.' USING ERRCODE = 'CA409';
    END IF;
    DELETE FROM latam.report_folders WHERE id = p_folder_id;   -- shares cascade
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam.udt_row_count_result;
END;
$$;
