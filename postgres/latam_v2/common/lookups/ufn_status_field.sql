-- =====================================================================
-- "LATAM_V2".ufn_status_field - the invoice status picklist field of an application code
-- (GP 'BMCRF_Status__c', SJO 'SJO_Estado__c', ROSPBU 'ROSPBU_Estado__c'); NULL for other codes.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_status_field(p_app_code text)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE upper(p_app_code) WHEN 'GP' THEN 'BMCRF_Status__c' WHEN 'SJO' THEN 'SJO_Estado__c'
                                  WHEN 'ROSPBU' THEN 'ROSPBU_Estado__c' END;
$$;
