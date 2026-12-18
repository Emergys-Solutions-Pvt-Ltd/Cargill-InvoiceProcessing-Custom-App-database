-- =====================================================================
-- latam_v3.usp_report_delete - Report details "Delete" (its views and subscriptions go with it)
-- Who may delete: the creator, an Admin, or a user with EDIT access to the report's folder.
-- Request:  p_module_id, p_report_id, p_user_id
-- Response: latam_v3.udt_row_count_result
-- Errors:   CA404 not found (or a private report of another user), CA409 may not delete it
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_report_delete(
    p_module_id  uuid,
    p_report_id  uuid,
    p_user_id    uuid
)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_report  latam_v3.udt_report_result := latam_v3.ufn_report_row(p_module_id, p_report_id, p_user_id);
    v_rows    integer;
BEGIN
    IF v_report.id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_report.can_edit THEN
        RAISE EXCEPTION 'You cannot delete this report (creator, Admin or folder editors only).' USING ERRCODE = 'CA409';
    END IF;

    DELETE FROM latam_v3.reports WHERE id = p_report_id;   -- report_views, report_subscriptions cascade
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
