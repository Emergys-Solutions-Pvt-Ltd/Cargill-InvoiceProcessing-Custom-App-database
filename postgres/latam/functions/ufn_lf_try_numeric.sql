-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_numeric - text -> numeric ('1234.5', '-3', '1234,5'), NULL when not a number.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_numeric(p text)
RETURNS numeric LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE WHEN btrim(p) ~ '^[-+]?[0-9]+([.][0-9]+)?([eE][-+]?[0-9]+)?$' THEN btrim(p)::numeric
                WHEN btrim(p) ~ '^[-+]?[0-9]+,[0-9]+$' THEN replace(btrim(p), ',', '.')::numeric END
$$;
-- Typed sheet columns (H-OR-DB-018): the same call on a numeric / integer column is the value itself.
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_numeric(p numeric)
RETURNS numeric LANGUAGE sql IMMUTABLE AS $$ SELECT p $$;
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_numeric(p integer)
RETURNS numeric LANGUAGE sql IMMUTABLE AS $$ SELECT p::numeric $$;
