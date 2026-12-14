-- =====================================================================
-- "LATAM_V2".usp_gp_invoice_update_details - GP Invoice Details "Save" (old gpp.usp_invoice_update_details)
-- Request:  p_invoice_code ("Name"), p_process_id, p_origin_city_id, p_destination_city_id,
--           p_claim_number (>= 0, NULL = 0), p_additional_info (blank = NULL, max 255 characters),
--           p_assigned_user_id (NULL clears), p_updated_by (kept for the API; not stored: no app_updated_by column)
-- Response: "LATAM_V2".udt_row_count_result
-- LATAM_V2 has no processes / cities tables: GP keeps process / origin / destination as Salesforce picklist text
-- ("BMCRF_Change_Process__c", "BMCRF_Origin__c", "BMCRF_Destination__c"), which this function leaves unchanged.
-- A non-NULL process / origin / destination id cannot be resolved and is rejected (CA400) as before.
-- Writes: "BMCRF_Claim_Number__c", "BMCRF_Additional_Info__c", "BMCRF_Assigned_User__c" (user_id::text),
--         "LastModifiedDate"
-- Errors:   CA400 negative claim number, unknown process / origin / destination, assigned user not active /
--           without GP access, additional info too long; CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_invoice_update_details(
    p_invoice_code         text,
    p_process_id           uuid    DEFAULT NULL,
    p_origin_city_id       uuid    DEFAULT NULL,
    p_destination_city_id  uuid    DEFAULT NULL,
    p_claim_number         numeric DEFAULT 0,
    p_additional_info      text    DEFAULT NULL,
    p_assigned_user_id     uuid    DEFAULT NULL,
    p_updated_by           uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id    varchar(18);
    v_rows          integer;
BEGIN
    SELECT v.id INTO v_invoice_id FROM "LATAM_V2".vw_gp_invoice_summary v WHERE v.invoice_code = p_invoice_code
    ORDER BY v.id LIMIT 1;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    IF coalesce(p_claim_number, 0) < 0 THEN
        RAISE EXCEPTION 'Claim number cannot be negative.' USING ERRCODE = 'CA400';
    END IF;
    IF p_process_id IS NOT NULL THEN
        RAISE EXCEPTION 'Selected process does not exist or is inactive.' USING ERRCODE = 'CA400';
    END IF;
    IF p_origin_city_id IS NOT NULL THEN
        RAISE EXCEPTION 'Selected origin does not exist.' USING ERRCODE = 'CA400';
    END IF;
    IF p_destination_city_id IS NOT NULL THEN
        RAISE EXCEPTION 'Selected destination does not exist.' USING ERRCODE = 'CA400';
    END IF;
    IF p_assigned_user_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM "LATAM_V2".application_user u
        WHERE u.user_id = p_assigned_user_id AND u.is_active AND u.app_deleted_at IS NULL
          AND (lower(u.user_type) = 'admin' OR u.has_gpp_access)
    ) THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application.' USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".gp_invoice
       SET "BMCRF_Claim_Number__c"    = coalesce(p_claim_number, 0),
           "BMCRF_Additional_Info__c" = nullif(btrim(p_additional_info), ''),
           "BMCRF_Assigned_User__c"   = p_assigned_user_id::text,
           "LastModifiedDate"         = now()
     WHERE "Id" = v_invoice_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
EXCEPTION
    WHEN string_data_right_truncation THEN
        RAISE EXCEPTION 'Additional info is too long (max 255 characters).' USING ERRCODE = 'CA400';
END;
$$;
