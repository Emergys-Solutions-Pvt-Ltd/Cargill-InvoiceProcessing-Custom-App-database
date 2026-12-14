-- =====================================================================
-- "LATAM_V2".usp_invoice_view_delete - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users preferences -> ufn_user_default_views_remove, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
-- The result type moved from app.udt_row_count_result to "LATAM_V2".udt_row_count_result: drop the old signature first
DROP FUNCTION IF EXISTS "LATAM_V2".usp_invoice_view_delete(uuid, uuid, uuid);
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_delete(p_module_id uuid, p_view_id uuid, p_user_id uuid)
 RETURNS "LATAM_V2".udt_row_count_result
 LANGUAGE plpgsql
AS $function$
DECLARE
    v_view  "LATAM_V2".udt_invoice_view_result := "LATAM_V2".ufn_invoice_view_row(p_module_id, p_view_id, p_user_id);
    v_rows  integer;
BEGIN
    IF v_view.id IS NULL THEN
        RAISE EXCEPTION 'View not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_view.is_owner THEN
        RAISE EXCEPTION 'Only the creator of a view can delete it.' USING ERRCODE = 'CA409';
    END IF;

    DELETE FROM "LATAM_V2".invoice_views WHERE id = p_view_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    -- users' default views live in application_user.preferred_view (see ufn_user_preferences): clear this view there
    PERFORM "LATAM_V2".ufn_user_default_views_remove(p_view_id);

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$function$
;
