-- =====================================================================
-- "LATAM_V2".ufn_report_folder_check - checks that a user may put reports into a folder (EDIT access, same application as the module)
-- Errors: CA404 folder not found, CA400 the folder belongs to another application than the module, CA409 no EDIT access
-- Used by: usp_report_create, usp_report_update
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_folder_check(p_module_id uuid, p_folder_id uuid, p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app uuid;
BEGIN
    SELECT f.application_id INTO v_app FROM "LATAM_V2".report_folders f WHERE f.id = p_folder_id;
    IF v_app IS NULL THEN
        RAISE EXCEPTION 'Report folder not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app.app_modules m WHERE m.id = p_module_id AND m.application_id = v_app) THEN
        RAISE EXCEPTION 'The folder belongs to another application.' USING ERRCODE = 'CA400';
    END IF;
    IF "LATAM_V2".ufn_report_folder_access(p_folder_id, p_user_id) IS DISTINCT FROM 'EDIT' THEN
        RAISE EXCEPTION 'You cannot add reports to this folder.' USING ERRCODE = 'CA409';
    END IF;
END;
$$;
