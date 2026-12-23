-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_ref_text - app master-data id -> the text written to the Salesforce field (process: code; the others: name). Inverse of ufn_lf_ref_id.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_ref_text(p_kind text, p uuid)
RETURNS text LANGUAGE sql STABLE AS $$
    SELECT CASE p_kind
        WHEN 'station' THEN (SELECT x.station_name FROM latam.app_country_stations x WHERE x.id = p)
        WHEN 'process' THEN (SELECT x.code FROM latam.app_processes x WHERE x.id = p)
        WHEN 'city'    THEN (SELECT x.name FROM latam.app_cities x WHERE x.id = p)
        WHEN 'country' THEN (SELECT x.name FROM latam.app_countries x WHERE x.id = p)
        WHEN 'bu'      THEN (SELECT x.name FROM latam.app_business_units x WHERE x.id = p)
        WHEN 'erp'     THEN (SELECT x.name FROM latam.sjo_erp_systems x WHERE x.id = p)
        WHEN 'team'    THEN (SELECT x.name FROM latam.app_teams x WHERE x.id = p)
    END
$$;
