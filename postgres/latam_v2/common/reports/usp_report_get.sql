-- =====================================================================
-- "LATAM_V2".usp_report_get - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_get(p_module_id uuid, p_report_id uuid, p_user_id uuid)
 RETURNS "LATAM_V2".udt_report_result
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_result "LATAM_V2".udt_report_result;
BEGIN
    v_result := "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
    IF v_result.id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;

    INSERT INTO "LATAM_V2".report_views (report_id, user_id, viewed_at)
    VALUES (p_report_id, p_user_id, now())
    ON CONFLICT ON CONSTRAINT pk_report_views DO UPDATE SET viewed_at = EXCLUDED.viewed_at;

    v_result.last_viewed_at := date_trunc('second', now());
    RETURN v_result;
END;
$function$
;
