-- =====================================================================
-- "LATAM_V2".usp_gp_invoice_update_status - change a GP invoice's status (old gpp.usp_invoice_update_status)
-- Request:  p_invoice_code ("Name"), p_status (a value of the GP picklist BMCRF_Status__c, case-insensitive)
-- Response: "LATAM_V2".udt_row_count_result
-- The old function only validated the status against app.statuses (no transition rules); the allowed values
-- now come from ufn_picklist_values(<GP app_id>, 'BMCRF_Status__c').
-- Writes: "BMCRF_Status__c", "LastModifiedDate"
-- Errors:   CA400 unknown status, CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_invoice_update_status(p_invoice_code text, p_status text)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app_id    uuid := "LATAM_V2".ufn_app_id('GP');
    v_status    text;
    v_rows      integer;
BEGIN
    SELECT s.value_code INTO v_status
    FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'BMCRF_Status__c') s
    WHERE lower(s.value_code) = lower(btrim(p_status))
    LIMIT 1;
    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Status must be one of %.',
            (SELECT string_agg(value_code, ', ' ORDER BY display_order NULLS LAST, value_label)
             FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'BMCRF_Status__c'))
            USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".gp_invoice i
       SET "BMCRF_Status__c" = v_status, "LastModifiedDate" = now()
     WHERE i."Id" = (SELECT v.id FROM "LATAM_V2".vw_gp_invoice_summary v
                     WHERE v.invoice_code = p_invoice_code ORDER BY v.id LIMIT 1);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
