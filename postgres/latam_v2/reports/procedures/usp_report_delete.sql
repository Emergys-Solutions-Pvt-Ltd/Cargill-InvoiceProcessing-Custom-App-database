-- =====================================================================
-- "LATAM_V2".usp_report_delete - Report details "Delete" (its views and subscriptions go with it)
-- Only the creator may delete a report.
-- Request:  p_module_id, p_report_id, p_user_id
-- Response: app.udt_row_count_result
-- Errors:   CA404 not found (or a private report of another user), CA409 not the creator
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_delete(
    p_module_id  uuid,
    p_report_id  uuid,
    p_user_id    uuid
)
RETURNS app.udt_row_count_result
LANGUAGE plpgsql
AS $$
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
    RETURN ROW(v_rows)::app.udt_row_count_result;
END;
$$;
