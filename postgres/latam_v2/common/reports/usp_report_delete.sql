-- =====================================================================
-- "LATAM_V2".usp_report_delete - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
-- The result type moved from app.udt_row_count_result to "LATAM_V2".udt_row_count_result: drop the old signature first
DROP FUNCTION IF EXISTS "LATAM_V2".usp_report_delete(uuid, uuid, uuid);
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_delete(p_module_id uuid, p_report_id uuid, p_user_id uuid)
 RETURNS "LATAM_V2".udt_row_count_result
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_report  "LATAM_V2".udt_report_result := "LATAM_V2".ufn_report_row(p_module_id, p_report_id, p_user_id);
    v_rows    integer;
BEGIN
    IF v_report.id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_report.is_owner THEN
        RAISE EXCEPTION 'Only the creator of a report can delete it.' USING ERRCODE = 'CA409';
    END IF;

    DELETE FROM "LATAM_V2".reports WHERE id = p_report_id;   -- report_views, report_subscriptions cascade
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$function$
;
