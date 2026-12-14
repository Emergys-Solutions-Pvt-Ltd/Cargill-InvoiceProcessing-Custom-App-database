-- =====================================================================
-- latam_v3.ufn_invoice_view_default - definition of the built-in "All Invoices" view of a module: the columns
-- the invoice list always showed for its application, no filters, newest reception date first.
-- Returns NULL for an unknown module.
-- Used by: usp_invoice_view_list, usp_invoice_view_run
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_invoice_view_default(p_module_id uuid)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
    SELECT jsonb_build_object(
               'columns', CASE a.db_schema
                   WHEN 'sjo' THEN '["invoice_code", "reception_date", "country_id", "business_unit_id", "erp_system_id",
                                     "id_fiscal", "ab_number", "ab_name", "assigned_user_name", "status"]'::jsonb
                   ELSE '["invoice_code", "reception_date", "email_reception_date", "invoice_1a", "invoice_2a",
                          "country_station", "vendor_name", "cuit", "status"]'::jsonb
               END,
               'filters', '[]'::jsonb,
               'show', 'all',
               'dateField', NULL,
               'range', 'all-time',
               'sortBy', 'reception_date',
               'sortDir', 'desc')
    FROM latam_v3.app_modules m
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE m.id = p_module_id;
$$;
