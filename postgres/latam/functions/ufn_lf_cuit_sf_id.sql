-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_cuit_sf_id - a CUIT / ID Fiscal as the user types it -> the Salesforce Id of that row in the app's CUIT table
-- (GP: ros_cuit; sjo_cuit / rospbu_cuit; digits compared), for the invoice's ID Fiscal lookup field. NULL when no CUIT row has it.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_cuit_sf_id(p_app text, p text)
RETURNS text LANGUAGE sql STABLE AS $$
    SELECT CASE p_app
        WHEN 'gpp'    THEN (SELECT c.id FROM latam.ros_cuit c WHERE regexp_replace(c.name, '\D', '', 'g') = regexp_replace(p, '\D', '', 'g')
                            AND regexp_replace(p, '\D', '', 'g') <> '' ORDER BY c.id LIMIT 1)
        WHEN 'sjo'    THEN (SELECT c.id FROM latam.sjo_cuit c WHERE regexp_replace(c.name, '\D', '', 'g') = regexp_replace(p, '\D', '', 'g')
                            AND regexp_replace(p, '\D', '', 'g') <> '' ORDER BY c.id LIMIT 1)
        WHEN 'rospbu' THEN (SELECT c.id FROM latam.rospbu_cuit c WHERE regexp_replace(c.name, '\D', '', 'g') = regexp_replace(p, '\D', '', 'g')
                            AND regexp_replace(p, '\D', '', 'g') <> '' ORDER BY c.id LIMIT 1)
    END
$$;
