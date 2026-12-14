-- =====================================================================
-- "LATAM_V2".usp_report_update - Report builder "Save" of an existing report, and the details page "Save"
-- Who may change a report: its creator, an Admin, or a user with EDIT access to its folder (udt_report_result.can_edit).
-- The report type cannot change.
-- Request:  p_module_id, p_report_id, p_user_id, p_name, p_description (NULL/blank = none), p_is_public,
--           p_definition (see "LATAM_V2".ufn_report_build),
--           p_set_folder true = also move the report to p_folder_id (NULL = out of any folder); false = keep its folder
-- Response: "LATAM_V2".udt_report_result
-- Errors:   CA400 blank / too long name, invalid definition, folder of another application,
--           CA404 not found (or not visible to the user), CA409 may not change it, no EDIT access to the new folder,
--           name already used by another report of the module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_update(
    p_module_id    uuid,
    p_report_id    uuid,
    p_user_id      uuid,
    p_name         text,
    p_description  text    DEFAULT NULL,
    p_is_public    boolean DEFAULT false,
    p_definition   jsonb   DEFAULT NULL,
    p_set_folder   boolean DEFAULT false,
    p_folder_id    uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_report_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_name    text := btrim(coalesce(p_name, ''));
    v_report  "LATAM_V2".udt_report_result := "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
BEGIN
    IF v_report.id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_report.can_edit THEN
        RAISE EXCEPTION 'You cannot change this report. Use Save As to keep your own copy.' USING ERRCODE = 'CA409';
    END IF;
    IF v_name = '' THEN
        RAISE EXCEPTION 'Report name is required.' USING ERRCODE = 'CA400';
    END IF;
    IF length(v_name) > 200 OR length(btrim(coalesce(p_description, ''))) > 1000 THEN
        RAISE EXCEPTION 'Name is limited to 200 characters and description to 1000.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(p_set_folder, false) AND p_folder_id IS NOT NULL THEN
        PERFORM "LATAM_V2".ufn_report_folder_check(p_module_id, p_folder_id, p_user_id);
    END IF;
    PERFORM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, v_report.report_type, p_definition);
    IF EXISTS (SELECT 1 FROM "LATAM_V2".reports
               WHERE module_id = p_module_id AND lower(name) = lower(v_name) AND id <> p_report_id) THEN
        RAISE EXCEPTION 'A report named ''%'' already exists', v_name USING ERRCODE = 'CA409';
    END IF;

    UPDATE "LATAM_V2".reports
    SET name = v_name,
        description = nullif(btrim(p_description), ''),
        is_public = coalesce(p_is_public, false),
        definition = p_definition,
        folder_id = CASE WHEN coalesce(p_set_folder, false) THEN p_folder_id ELSE folder_id END,
        updated_at = now()
    WHERE id = p_report_id;

    RETURN "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
END;
$$;
