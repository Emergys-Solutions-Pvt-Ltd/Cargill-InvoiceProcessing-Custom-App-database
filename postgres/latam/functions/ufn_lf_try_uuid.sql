-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_uuid - text -> uuid, NULL when the text is not a uuid (Salesforce sheet columns are text).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_uuid(p text)
RETURNS uuid LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE WHEN btrim(p) ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN btrim(p)::uuid END
$$;
