-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_ref_id - a Salesforce picklist / text value -> the id of the kept app master-data row (case-insensitive, by code or name).
-- p_kind: station | process | city | country | bu | erp | team. NULL when no match (the text stays in the sheet column).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_ref_id(p_kind text, p text)
RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT CASE p_kind
        WHEN 'station' THEN (SELECT x.id FROM latam.app_country_stations x
                             WHERE lower(x.station_name) = lower(btrim(p)) OR lower(x.display_name) = lower(btrim(p)) ORDER BY x.country_code LIMIT 1)
        WHEN 'process' THEN (SELECT x.id FROM latam.app_processes x WHERE lower(x.code) = lower(btrim(p)) OR lower(x.name) = lower(btrim(p)) ORDER BY (lower(x.code) = lower(btrim(p))) DESC LIMIT 1)
        WHEN 'city'    THEN (SELECT x.id FROM latam.app_cities x WHERE lower(x.name) = lower(btrim(p)) OR lower(x.code) = lower(btrim(p)) ORDER BY x.name LIMIT 1)
        WHEN 'country' THEN (SELECT x.id FROM latam.app_countries x WHERE lower(x.code) = lower(btrim(p)) OR lower(x.name) = lower(btrim(p)) LIMIT 1)
        WHEN 'bu'      THEN (SELECT x.id FROM latam.app_business_units x WHERE lower(x.code) = lower(btrim(p)) OR lower(x.name) = lower(btrim(p)) LIMIT 1)
        WHEN 'erp'     THEN (SELECT x.id FROM latam.sjo_erp_systems x WHERE lower(x.code) = lower(btrim(p)) OR lower(x.name) = lower(btrim(p)) LIMIT 1)
        WHEN 'team'    THEN (SELECT x.id FROM latam.app_teams x WHERE lower(x.name) = lower(btrim(p)) OR lower(x.code) = lower(btrim(p)) ORDER BY (lower(x.name) = lower(btrim(p))) DESC LIMIT 1)
    END
$$;
