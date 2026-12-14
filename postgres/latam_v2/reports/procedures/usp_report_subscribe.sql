-- =====================================================================
-- latam_v3.usp_report_subscribe - Report details "Subscribe" / "Unsubscribe" (Reports "Subscribed" filter)
-- Request:  p_module_id, p_report_id, p_user_id, p_subscribe (true = subscribe, false = unsubscribe;
--           both are idempotent)
-- Response: latam_v3.udt_report_result (is_subscribed updated)
-- Errors:   CA404 not found in this module, or a private report of another user
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_report_subscribe(
    p_module_id  uuid,
    p_report_id  uuid,
    p_user_id    uuid,
    p_subscribe  boolean DEFAULT true
)
RETURNS latam_v3.udt_report_result
LANGUAGE plpgsql
AS $$
BEGIN
    IF (latam_v3.ufn_report_row(p_module_id, p_report_id, p_user_id)).id IS NULL THEN
        RAISE EXCEPTION 'Report not found.' USING ERRCODE = 'CA404';
    END IF;

    IF coalesce(p_subscribe, true) THEN
        INSERT INTO latam_v3.report_subscriptions (report_id, user_id)
        VALUES (p_report_id, p_user_id)
        ON CONFLICT ON CONSTRAINT pk_report_subscriptions DO NOTHING;
    ELSE
        DELETE FROM latam_v3.report_subscriptions WHERE report_id = p_report_id AND user_id = p_user_id;
    END IF;

    RETURN latam_v3.ufn_report_row(p_module_id, p_report_id, p_user_id);
END;
$$;
