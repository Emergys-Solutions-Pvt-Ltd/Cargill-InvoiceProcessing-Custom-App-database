-- =====================================================================
-- latam.usp_integration_get - one integration with its extraction profiles
-- Request:  p_integration_id
-- Response: SETOF latam.udt_integration_result (no row when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_integration_get(p_integration_id uuid)
RETURNS SETOF latam.udt_integration_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.*
    FROM latam.app_integrations i
    CROSS JOIN LATERAL latam.ufn_integration_row(i.id) r
    WHERE i.id = p_integration_id;
$$;
