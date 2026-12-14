-- =====================================================================
-- "LATAM_V2".usp_report_field_list - Report builder "Fields" panel: what a report of the type can show, filter,
-- group and sort by in this module's app ("LATAM_V2".ufn_report_catalog)
-- Request:  p_module_id, p_report_type INVOICES | INVOICE_HISTORY (case-insensitive)
-- Response: SETOF "LATAM_V2".udt_report_field_result, in panel order (history, invoice, then the app's own columns)
-- Errors:   CA400 invalid type, CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_field_list(
    p_module_id    uuid,
    p_report_type  text
)
RETURNS SETOF "LATAM_V2".udt_report_field_result
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF upper(btrim(coalesce(p_report_type, ''))) NOT IN ('INVOICES', 'INVOICE_HISTORY', 'GP_PO_LINES', 'GP_PO_IMPUTATION') THEN
        RAISE EXCEPTION 'Report type must be INVOICES, INVOICE_HISTORY, GP_PO_LINES or GP_PO_IMPUTATION.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app.app_modules WHERE id = p_module_id) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN QUERY
    SELECT c.field_key, c.label, c.data_type, c.group_name, c.sort_order
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, p_report_type) c
    ORDER BY c.sort_order;
END;
$$;
