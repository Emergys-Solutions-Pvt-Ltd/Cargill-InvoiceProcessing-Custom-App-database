-- =====================================================================
-- "LATAM_V2".usp_sjo_invoice_update_status - sets the status ("SJO_Estado__c") of an SJO invoice (port of
-- sjo.usp_invoice_update_status). Allowed: active values of the SJO app's SJO_Estado__c picklist
-- (ufn_picklist_values), matched case-insensitively and stored as the picklist value.
-- Request:  p_invoice_code ("Name"), p_status
-- Response: "LATAM_V2".udt_row_count_result
-- Errors:   CA400 unknown status, CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_invoice_update_status(p_invoice_code text, p_status text)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app_id  uuid := "LATAM_V2".ufn_app_id('SJO');
    v_status  text;
    v_rows    integer;
BEGIN
    SELECT s.value_code INTO v_status
    FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'SJO_Estado__c') s
    WHERE lower(s.value_code) = lower(btrim(p_status))
    LIMIT 1;
    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Status must be one of %.',
            (SELECT string_agg(value_code, ', ' ORDER BY o) FROM (
                SELECT value_code, min(display_order) AS o
                FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'SJO_Estado__c') GROUP BY value_code) s)
            USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".sjo_invoice
       SET "SJO_Estado__c" = v_status, "LastModifiedDate" = now()
     WHERE "Name" = p_invoice_code AND app_deleted_at IS NULL AND NOT coalesce("IsDeleted", false);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
