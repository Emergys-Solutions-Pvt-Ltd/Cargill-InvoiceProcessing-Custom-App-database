-- GENERATED from common/invoices/templates/procedures/usp_invoice_update_status.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.usp_rospbu_invoice_update_status - set a ROSPBU invoice's status (active latam_v3.app_statuses code,
-- matched case-insensitively)
-- Request:  p_invoice_code, p_status
-- Response: latam_v3.udt_row_count_result
-- Errors:   CA400 unknown / inactive status, CA404 invoice not found
-- DEPRECATED (phase 1, D3): no role / team / transition check. Use latam_v3.usp_invoice_transition.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_invoice_update_status(p_invoice_code text, p_status text)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_status    text;
    v_rows      integer;
BEGIN
    SELECT code INTO v_status FROM latam_v3.app_statuses WHERE lower(code) = lower(p_status) AND is_active;
    IF v_status IS NULL THEN
        RAISE EXCEPTION 'Status must be one of %.',
            (SELECT string_agg(code, ', ' ORDER BY sort_order) FROM latam_v3.app_statuses WHERE is_active)
            USING ERRCODE = 'CA400';
    END IF;

    UPDATE latam_v3.rospbu_invoices SET status = v_status, updated_at = now(), row_version = row_version + 1 WHERE invoice_code = p_invoice_code;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
