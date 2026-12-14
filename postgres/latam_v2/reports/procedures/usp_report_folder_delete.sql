-- =====================================================================
-- "LATAM_V2".usp_report_folder_delete - deletes an empty report folder (Admin users only)
-- Request:  p_module_id, p_folder_id, p_user_id
-- Response: app.udt_row_count_result
-- Errors:   CA404 unknown module / folder, CA409 not an Admin, the folder still has reports
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_folder_delete(p_module_id uuid, p_folder_id uuid, p_user_id uuid)
RETURNS app.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app  uuid;
    v_rows integer;
BEGIN
    SELECT m.application_id INTO v_app FROM app.app_modules m WHERE m.id = p_module_id;
    IF v_app IS NULL OR NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE id = p_folder_id AND application_id = v_app) THEN
        RAISE EXCEPTION 'Report folder not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app_auth.users WHERE id = p_user_id AND role = 'Admin') THEN
        RAISE EXCEPTION 'Only Admin users can manage report folders.' USING ERRCODE = 'CA409';
    END IF;
    IF EXISTS (SELECT 1 FROM "LATAM_V2".reports WHERE folder_id = p_folder_id) THEN
        RAISE EXCEPTION 'The folder still has reports. Move or delete them first.' USING ERRCODE = 'CA409';
    END IF;
    DELETE FROM "LATAM_V2".report_folders WHERE id = p_folder_id;   -- shares cascade
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::app.udt_row_count_result;
END;
$$;
