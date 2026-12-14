-- =====================================================================
-- "LATAM_V2".usp_report_field_list - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_field_list(p_module_id uuid, p_report_type text)
 RETURNS SETOF "LATAM_V2".udt_report_field_result
 LANGUAGE plpgsql
 STABLE
AS $function$
BEGIN
    IF upper(btrim(coalesce(p_report_type, ''))) NOT IN ('INVOICES', 'INVOICE_HISTORY') THEN
        RAISE EXCEPTION 'Report type must be INVOICES or INVOICE_HISTORY.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master WHERE app_id = p_module_id AND is_active AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN QUERY
    SELECT c.field_key, c.label, c.data_type, c.group_name, c.sort_order
    FROM "LATAM_V2".ufn_report_catalog(p_module_id, p_report_type) c
    ORDER BY c.sort_order;
END;
$function$
;
