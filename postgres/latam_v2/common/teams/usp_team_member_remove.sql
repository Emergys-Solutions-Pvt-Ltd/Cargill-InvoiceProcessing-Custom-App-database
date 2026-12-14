-- =====================================================================
-- "LATAM_V2".usp_team_member_remove - Admin Configuration "Remove" (port of app.usp_team_member_remove)
-- Soft-deletes the team_user_mapping rows (app_deleted_at / app_deleted_by); the application_user is kept.
-- Request:  p_module_id, p_member_ids (team_user_id; ids of another module are ignored)
-- Response: "LATAM_V2".udt_row_count_result (number removed)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_team_member_remove(p_module_id uuid, p_member_ids uuid[])
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    UPDATE "LATAM_V2".team_user_mapping
       SET app_deleted_at = now(),
           app_deleted_by = coalesce("LATAM_V2".ufn_current_user_id()::text, current_user)
     WHERE app_id = p_module_id AND team_user_id = ANY (coalesce(p_member_ids, '{}')) AND app_deleted_at IS NULL;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
