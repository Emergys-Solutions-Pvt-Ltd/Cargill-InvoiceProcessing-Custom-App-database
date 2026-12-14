-- =====================================================================
-- "LATAM_V2".usp_report_get - Report details page: one report, and records that the user viewed it
-- ("LATAM_V2".report_views, used by the "Recently Viewed" filter).
-- Request:  p_module_id, p_report_id, p_user_id
-- Response: "LATAM_V2".udt_report_result (last_viewed_at = this view)
-- Errors:   CA404 not found in this module, or a private report of another user
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_get(
    p_module_id  uuid,
    p_report_id  uuid,
    p_user_id    uuid
)
RETURNS "LATAM_V2".udt_report_result
LANGUAGE plpgsql
AS $$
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
$$;
