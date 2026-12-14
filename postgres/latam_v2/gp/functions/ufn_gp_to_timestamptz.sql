-- =====================================================================
-- "LATAM_V2".ufn_gp_to_timestamptz - a GP Salesforce Date-Time value stored as text (varchar 255 in gp_invoice)
-- -> timestamptz(0) (e.g. '2026-12-10T13:45:00.000+0000'); NULL when empty or not a valid timestamp.
-- A bare date ('2026-12-10') is read as midnight UTC.
-- Request:  p_value text   Response: timestamp(0) with time zone
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_gp_to_timestamptz(p_value text)
RETURNS timestamp(0) with time zone
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    IF p_value IS NULL OR btrim(p_value) = '' THEN
        RETURN NULL;
    END IF;
    IF btrim(p_value) ~ '^\d{4}-\d{2}-\d{2}$' THEN
        RETURN (btrim(p_value) || 'T00:00:00+00:00')::timestamptz;
    END IF;
    RETURN btrim(p_value)::timestamptz;
EXCEPTION
    WHEN others THEN RETURN NULL;
END;
$$;
