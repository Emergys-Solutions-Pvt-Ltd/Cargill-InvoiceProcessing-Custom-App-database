-- =====================================================================
-- "LATAM_V2".usp_report_create - Report builder "Save" of a new report, and "Save As" (a copy under a new name)
-- Request:  p_module_id, p_user_id (creator), p_name, p_description (NULL/blank = none), p_is_public,
--           p_report_type INVOICES | INVOICE_HISTORY | GP_PO_LINES | GP_PO_IMPUTATION (case-insensitive),
--           p_definition (see "LATAM_V2".ufn_report_build), p_folder_id (NULL = no folder; else the user needs EDIT access to it
--           and it must belong to the module's application)
-- Response: "LATAM_V2".udt_report_result (the new report)
-- Errors:   CA400 blank / too long name, invalid type or definition ("LATAM_V2".ufn_report_build), folder of another application,
--           CA404 unknown module or folder, CA409 name already used in this module, no EDIT access to the folder
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_create(
    p_module_id    uuid,
    p_user_id      uuid,
    p_name         text,
    p_description  text    DEFAULT NULL,
    p_is_public    boolean DEFAULT false,
    p_report_type  text    DEFAULT 'INVOICES',
    p_definition   jsonb   DEFAULT NULL,
    p_folder_id    uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_report_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_name  text := btrim(coalesce(p_name, ''));
    v_type  text := upper(btrim(coalesce(p_report_type, '')));
    v_id    uuid;
BEGIN
    IF v_name = '' THEN
        RAISE EXCEPTION 'Report name is required.' USING ERRCODE = 'CA400';
    END IF;
    IF length(v_name) > 200 OR length(btrim(coalesce(p_description, ''))) > 1000 THEN
        RAISE EXCEPTION 'Name is limited to 200 characters and description to 1000.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app.app_modules WHERE id = p_module_id) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF p_folder_id IS NOT NULL THEN
        PERFORM "LATAM_V2".ufn_report_folder_check(p_module_id, p_folder_id, p_user_id);
    END IF;
    PERFORM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, v_type, p_definition);
    IF EXISTS (SELECT 1 FROM "LATAM_V2".reports WHERE module_id = p_module_id AND lower(name) = lower(v_name)) THEN
        RAISE EXCEPTION 'A report named ''%'' already exists', v_name USING ERRCODE = 'CA409';
    END IF;

    INSERT INTO "LATAM_V2".reports (module_id, name, description, is_public, report_type, definition, created_by, folder_id)
    VALUES (p_module_id, v_name, nullif(btrim(p_description), ''), coalesce(p_is_public, false), v_type, p_definition, p_user_id, p_folder_id)
    RETURNING id INTO v_id;

    RETURN "LATAM_V2".ufn_report_row(p_module_id, v_id, p_user_id);
END;
$$;
