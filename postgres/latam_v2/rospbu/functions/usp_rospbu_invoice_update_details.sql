-- =====================================================================
-- "LATAM_V2".usp_rospbu_invoice_update_details - Invoice Details "Save" of a ROSPBU invoice
-- (port of rospbu.usp_invoice_update_details; same parameters)
-- Request:  p_invoice_code ("Name"), p_process_id, p_origin_city_id, p_destination_city_id, p_claim_number,
--           p_additional_info, p_assigned_user_id, p_updated_by
-- Response: udt_row_count_result. CA404 unknown invoice; CA400 negative claim number, a process / origin /
--           destination given (LATAM_V2 has no processes or cities, so none can exist), assigned user not active
--           or without ROSPBU access (Admin passes), additional info over 255 characters.
-- Stored: additional info -> "BMCRF_Inv_Adicional_Info__c" (varchar 255), assigned user -> "ROSPBU_Assign_To__c"
--         (user_id as text), "LastModifiedDate" = now(). claim_number has no LATAM_V2 column: validated, not stored.
--         p_updated_by is not stored ("LastModifiedById" is a Salesforce id; no app_updated_by column).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_rospbu_invoice_update_details(
    p_invoice_code        text,
    p_process_id          uuid    DEFAULT NULL,
    p_origin_city_id      uuid    DEFAULT NULL,
    p_destination_city_id uuid    DEFAULT NULL,
    p_claim_number        numeric DEFAULT 0,
    p_additional_info     text    DEFAULT NULL,
    p_assigned_user_id    uuid    DEFAULT NULL,
    p_updated_by          uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id    varchar(18);
    v_rows          integer;
BEGIN
    SELECT i."Id" INTO v_invoice_id
    FROM "LATAM_V2".rospbu_invoice i
    WHERE i."Name" = p_invoice_code AND i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false)
    ORDER BY i."CreatedDate" DESC NULLS LAST, i."Id"
    LIMIT 1;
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
          AND (lower(u.user_type) = 'admin' OR u.has_rospbu_access)
    ) THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application.' USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".rospbu_invoice
       SET "BMCRF_Inv_Adicional_Info__c" = nullif(btrim(p_additional_info), ''),
           "ROSPBU_Assign_To__c"         = p_assigned_user_id::text,
           "LastModifiedDate"            = now()
     WHERE "Id" = v_invoice_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
EXCEPTION
    WHEN string_data_right_truncation THEN
        RAISE EXCEPTION 'Additional info is too long (max 255 characters).' USING ERRCODE = 'CA400';
END;
$$;
