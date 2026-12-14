-- =====================================================================
-- "LATAM_V2".usp_rospbu_invoice_update_status - sets "ROSPBU_Estado__c" of a ROSPBU invoice
-- (port of rospbu.usp_invoice_update_status; same parameters)
-- Request:  p_invoice_code ("Name"), p_status (a ROSPBU_Estado__c picklist value, case-insensitive)
-- Response: udt_row_count_result. CA400 unknown status (lists the allowed values), CA404 unknown invoice.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_rospbu_invoice_update_status(p_invoice_code text, p_status text)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app_id    uuid := "LATAM_V2".ufn_app_id('ROSPBU');
    v_status    text;
    v_rows      integer;
BEGIN
    SELECT s.value_code INTO v_status
    FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'ROSPBU_Estado__c') s
    WHERE lower(s.value_code) = lower(p_status)
    LIMIT 1;
    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Status must be one of %.',
            (SELECT string_agg(value_code, ', ' ORDER BY display_order, value_code)
             FROM (SELECT value_code, min(display_order) AS display_order
                   FROM "LATAM_V2".ufn_picklist_values(v_app_id, 'ROSPBU_Estado__c') GROUP BY value_code) s)
            USING ERRCODE = 'CA400';
    END IF;

    UPDATE "LATAM_V2".rospbu_invoice
       SET "ROSPBU_Estado__c" = v_status, "LastModifiedDate" = now()
     WHERE "Name" = p_invoice_code AND app_deleted_at IS NULL AND NOT coalesce("IsDeleted", false);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
