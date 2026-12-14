-- =====================================================================
-- "LATAM_V2".ufn_as_uuid - text -> uuid, NULL when the text is not a uuid (Salesforce user ids are not)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_as_uuid(p_text text)
RETURNS uuid
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE WHEN p_text ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN p_text::uuid END;
$$;
