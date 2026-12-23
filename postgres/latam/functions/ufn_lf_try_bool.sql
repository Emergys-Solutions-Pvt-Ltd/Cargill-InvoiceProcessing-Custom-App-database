-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_bool - text -> boolean ('true'/'1'/'yes'/'si' and 'false'/'0'/'no'), NULL otherwise.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_bool(p text)
RETURNS boolean LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE WHEN lower(btrim(p)) IN ('true', 't', '1', 'yes', 'y', 'si', 'sí') THEN true
                WHEN lower(btrim(p)) IN ('false', 'f', '0', 'no', 'n') THEN false END
$$;
-- Typed sheet columns (H-OR-DB-018): the same call on a boolean column is the value itself.
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_bool(p boolean)
RETURNS boolean LANGUAGE sql IMMUTABLE AS $$ SELECT p $$;
