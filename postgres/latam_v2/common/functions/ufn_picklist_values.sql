-- =====================================================================
-- "LATAM_V2".ufn_picklist_values - active values of one Salesforce picklist field of an app, in display order.
-- Request:  p_app_id, p_field_api_name (e.g. 'BMCRF_Status__c')
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_picklist_values(p_app_id uuid, p_field_api_name text)
RETURNS TABLE (value_code varchar(255), value_label varchar(255), display_order integer)
LANGUAGE sql
STABLE
AS $$
    SELECT v.value_code, v.value_label, v.display_order
    FROM "LATAM_V2".picklist_master p
    JOIN "LATAM_V2".picklist_value_master v ON v.picklist_id = p.picklist_id
    JOIN "LATAM_V2".application_master a ON a.app_id = p.app_id
    WHERE p.app_id = p_app_id AND p."SF_source_field_api_name" = p_field_api_name
      -- only the '<APP>-Invoice' object: SJO / ROSPBU repeat *_Estado__c on '<APP>-Configuration-Data' with other values
      AND upper(p."SF_source_object_name") = upper(a.app_code) || '-INVOICE'
      AND p.is_active AND p.app_deleted_at IS NULL AND v.is_active AND v.app_deleted_at IS NULL
    ORDER BY v.display_order NULLS LAST, v.value_label;
$$;
