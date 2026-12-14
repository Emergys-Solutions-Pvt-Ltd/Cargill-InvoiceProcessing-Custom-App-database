-- =====================================================================
-- "LATAM_V2".usp_report_update - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_update(p_module_id uuid, p_report_id uuid, p_user_id uuid, p_name text, p_description text DEFAULT NULL::text, p_is_public boolean DEFAULT false, p_definition jsonb DEFAULT NULL::jsonb)
 RETURNS "LATAM_V2".udt_report_result
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_name    text := btrim(coalesce(p_name, ''));
    v_report  "LATAM_V2".udt_report_result := "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
BEGIN
    IF v_report.id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_report.is_owner THEN
        RAISE EXCEPTION 'Only the creator of a report can change it. Use Save As to keep your own copy.' USING ERRCODE = 'CA409';
    END IF;
    IF v_name = '' THEN
        RAISE EXCEPTION 'Report name is required.' USING ERRCODE = 'CA400';
    END IF;
    IF length(v_name) > 200 OR length(btrim(coalesce(p_description, ''))) > 1000 THEN
        RAISE EXCEPTION 'Name is limited to 200 characters and description to 1000.' USING ERRCODE = 'CA400';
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
        updated_at = now()
    WHERE id = p_report_id;

    RETURN "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
END;
$function$
;
