-- =====================================================================
-- "LATAM_V2".ufn_invoice_view_default - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_view_default(p_module_id uuid)
 RETURNS jsonb
 LANGUAGE sql
 STABLE
AS $function$
    SELECT jsonb_build_object(
               'columns', CASE "LATAM_V2".ufn_module_schema(a.app_code)
                   WHEN 'sjo' THEN -- sjo_invoice columns are catalog keys by name; the ID Fiscal number is the shared 'cuit' (sjo_cuit."Name")
                                   '["invoice_code", "reception_date", "SJO_Pais__c", "SJO_BU__c", "SJO_ERP__c",
                                     "cuit", "SJO_A_B_Number__c", "SJO_A_B_Name__c", "assigned_user_name", "status"]'::jsonb
                   ELSE '["invoice_code", "reception_date", "email_reception_date", "invoice_1a", "invoice_2a",
                          "country_station", "vendor_name", "cuit", "status"]'::jsonb
               END,
               'filters', '[]'::jsonb,
               'show', 'all',
               'dateField', NULL,
               'range', 'all-time',
               'sortBy', 'reception_date',
               'sortDir', 'desc')
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id;
$function$
;
