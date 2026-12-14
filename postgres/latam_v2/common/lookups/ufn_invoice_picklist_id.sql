-- =====================================================================
-- "LATAM_V2".ufn_invoice_picklist_id - picklist_master.picklist_id of one field of an app's INVOICE object
-- ('<APP_CODE>-Invoice', e.g. 'SJO-Invoice'). SJO_Estado__c / ROSPBU_Estado__c also exist on the
-- '<APP>-Configuration-Data' object with other values; this picks the invoice one only.
-- Request:  p_app_id, p_field_api_name (e.g. 'BMCRF_Status__c')
-- Response: uuid (NULL when the app has no such active picklist)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_picklist_id(p_app_id uuid, p_field_api_name text)
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
    SELECT p.picklist_id
    FROM "LATAM_V2".picklist_master p
    JOIN "LATAM_V2".application_master a ON a.app_id = p.app_id
    WHERE p.app_id = p_app_id AND p."SF_source_field_api_name" = p_field_api_name
      AND upper(p."SF_source_object_name") = upper(a.app_code) || '-INVOICE'
      AND p.is_active AND p.app_deleted_at IS NULL
    LIMIT 1;
$$;
