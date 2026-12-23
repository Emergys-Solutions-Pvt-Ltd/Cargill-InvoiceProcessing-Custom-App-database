-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_vendor_sf_id - vendor id as the app sees it (uuid made from the CUIT row Id) -> the Salesforce Id of the row in the app's CUIT table (GP: ros_cuit, user decision 2026-12-22; sjo_cuit / rospbu_cuit).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_vendor_sf_id(p_app text, p uuid)
RETURNS text LANGUAGE sql STABLE AS $$
    SELECT CASE p_app
        WHEN 'gpp'    THEN (SELECT c.id FROM latam.ros_cuit c WHERE latam.ufn_lf_text_uuid(c.id) = p)
        WHEN 'sjo'    THEN (SELECT c.id FROM latam.sjo_cuit c WHERE latam.ufn_lf_text_uuid(c.id) = p)
        WHEN 'rospbu' THEN (SELECT c.id FROM latam.rospbu_cuit c WHERE latam.ufn_lf_text_uuid(c.id) = p)
    END
$$;
