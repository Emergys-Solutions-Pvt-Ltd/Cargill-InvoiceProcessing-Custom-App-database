-- =====================================================================
-- latam.usp_integration_get_secret - encrypted credentials for the backend (worker, connection test)
-- Request:  p_integration_id
-- Response: SETOF latam.udt_integration_secret_result (no row when not found). Never sent to browsers.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_integration_get_secret(p_integration_id uuid)
RETURNS SETOF latam.udt_integration_secret_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(id, secret_ciphertext)::latam.udt_integration_secret_result
    FROM latam.app_integrations
    WHERE id = p_integration_id;
$$;
