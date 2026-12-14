-- =====================================================================
-- "LATAM_V2".usp_report_subscribe - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_subscribe(p_module_id uuid, p_report_id uuid, p_user_id uuid, p_subscribe boolean DEFAULT true)
 RETURNS "LATAM_V2".udt_report_result
 LANGUAGE plpgsql
AS $function$
BEGIN
    IF ("LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id)).id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;

    IF coalesce(p_subscribe, true) THEN
        INSERT INTO "LATAM_V2".report_subscriptions (report_id, user_id)
        VALUES (p_report_id, p_user_id)
        ON CONFLICT ON CONSTRAINT pk_report_subscriptions DO NOTHING;
    ELSE
        DELETE FROM "LATAM_V2".report_subscriptions WHERE report_id = p_report_id AND user_id = p_user_id;
    END IF;

    RETURN "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
END;
$function$
;
