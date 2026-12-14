-- =====================================================================
-- latam_v3.usp_integration_get - one integration with its extraction profiles
-- Request:  p_integration_id
-- Response: SETOF latam_v3.udt_integration_result (no row when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_integration_get(p_integration_id uuid)
RETURNS SETOF latam_v3.udt_integration_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.*
    FROM latam_v3.app_integrations i
    CROSS JOIN LATERAL latam_v3.ufn_integration_row(i.id) r
    WHERE i.id = p_integration_id;
$$;
