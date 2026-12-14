-- =====================================================================
-- "LATAM_V2".usp_report_create - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_create(p_module_id uuid, p_user_id uuid, p_name text, p_description text DEFAULT NULL::text, p_is_public boolean DEFAULT false, p_report_type text DEFAULT 'INVOICES'::text, p_definition jsonb DEFAULT NULL::jsonb)
 RETURNS "LATAM_V2".udt_report_result
 LANGUAGE plpgsql
AS $function$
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
    IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master WHERE app_id = p_module_id AND is_active AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    PERFORM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, v_type, p_definition);
    IF EXISTS (SELECT 1 FROM "LATAM_V2".reports WHERE module_id = p_module_id AND lower(name) = lower(v_name)) THEN
        RAISE EXCEPTION 'A report named ''%'' already exists', v_name USING ERRCODE = 'CA409';
    END IF;

    INSERT INTO "LATAM_V2".reports (module_id, name, description, is_public, report_type, definition, created_by)
    VALUES (p_module_id, v_name, nullif(btrim(p_description), ''), coalesce(p_is_public, false), v_type, p_definition, p_user_id)
    RETURNING id INTO v_id;

    RETURN "LATAM_V2".ufn_report_row(p_module_id, v_id, p_user_id);
END;
$function$
;
