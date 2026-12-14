-- =====================================================================
-- "LATAM_V2".ufn_like_contains - turns search text into an ILIKE "contains" pattern (NULL = no filter)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_like_contains(p_search text)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE
        WHEN p_search IS NULL OR btrim(p_search) = '' THEN NULL
        ELSE '%' || replace(replace(replace(btrim(p_search), '\', '\\'), '%', '\%'), '_', '\_') || '%'
    END;
$$;
