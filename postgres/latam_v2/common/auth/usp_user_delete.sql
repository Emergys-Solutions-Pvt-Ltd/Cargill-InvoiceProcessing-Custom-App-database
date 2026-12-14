-- =====================================================================
-- "LATAM_V2".usp_user_delete - Settings > Users "Delete" (port of app_auth.usp_user_delete): soft delete.
-- Sets application_user.app_deleted_at / app_deleted_by and soft-deletes the user's team_user_mapping rows.
-- Invoices keep their references (user columns hold user_id text; ufn_user_name still resolves the name).
-- Request:  p_user_id, p_deleted_by (the acting admin; NULL = app.user_id)
-- Response: "LATAM_V2".udt_row_count_result (1)
-- Errors:   CA400 deleting your own account; CA404 unknown or already deleted user
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_delete(p_user_id uuid, p_deleted_by uuid)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_actor text := coalesce(p_deleted_by, "LATAM_V2".ufn_current_user_id())::text;
    v_rows  integer;
BEGIN
    IF p_user_id = p_deleted_by THEN
        RAISE EXCEPTION 'You cannot delete your own account.' USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".application_user
       SET app_deleted_at = now(), app_deleted_by = coalesce(v_actor, current_user)
     WHERE user_id = p_user_id AND app_deleted_at IS NULL;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;

    UPDATE "LATAM_V2".team_user_mapping
       SET app_deleted_at = now(), app_deleted_by = coalesce(v_actor, current_user)
     WHERE user_id = p_user_id AND app_deleted_at IS NULL;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
