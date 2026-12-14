-- =====================================================================
-- latam_v3.usp_integration_get_secret - encrypted credentials for the backend (worker, connection test)
-- Request:  p_integration_id
-- Response: SETOF latam_v3.udt_integration_secret_result (no row when not found). Never sent to browsers.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_integration_get_secret(p_integration_id uuid)
RETURNS SETOF latam_v3.udt_integration_secret_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(id, secret_ciphertext)::latam_v3.udt_integration_secret_result
    FROM latam_v3.app_integrations
    WHERE id = p_integration_id;
$$;
