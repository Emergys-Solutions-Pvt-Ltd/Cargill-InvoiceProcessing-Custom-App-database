-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_jsonb - text -> jsonb, NULL when not valid JSON.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_jsonb(p text)
RETURNS jsonb LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    RETURN p::jsonb;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$;
