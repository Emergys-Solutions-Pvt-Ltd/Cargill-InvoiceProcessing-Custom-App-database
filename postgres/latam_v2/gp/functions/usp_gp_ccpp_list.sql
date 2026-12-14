-- =====================================================================
-- "LATAM_V2".usp_gp_ccpp_list - GP Invoice Detail "CCPP" tab: all CCPP rows of an invoice (old gpp.usp_ccpp_list)
-- Request:  p_invoice_code (gp_invoice."Name")
-- Response: SETOF "LATAM_V2".udt_gp_ccpp_result (gp_ccpp rows linked by "BMCRF_Link_Invoice__c", by "Id";
--           soft-deleted rows excluded)
-- Errors:   CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_ccpp_list(p_invoice_code text)
RETURNS SETOF "LATAM_V2".udt_gp_ccpp_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_invoice_id varchar(18);
BEGIN
    SELECT v.id INTO v_invoice_id FROM "LATAM_V2".vw_gp_invoice_summary v WHERE v.invoice_code = p_invoice_code
    ORDER BY v.id LIMIT 1;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN QUERY
        SELECT r.* FROM "LATAM_V2".ufn_gp_ccpp_rows(v_invoice_id, NULL) r ORDER BY r.id;
END;
$$;
