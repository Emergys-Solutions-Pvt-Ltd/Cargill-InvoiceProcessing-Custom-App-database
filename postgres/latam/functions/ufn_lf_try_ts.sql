-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_ts - text -> timestamptz (ISO date-time as Salesforce exports it, '...T10:00:00.000+0000', or a date); NULL when not valid.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_ts(p text)
RETURNS timestamptz LANGUAGE plpgsql STABLE AS $$
BEGIN
    IF p ~ '^\s*\d{4}-\d{2}-\d{2}([ T]\d{2}:\d{2}(:\d{2}(\.\d+)?)?)?\s*(Z|[+-]\d{2}(:?\d{2})?)?\s*$' THEN
        RETURN btrim(p)::timestamptz;
    ELSIF p ~ '^\s*\d{1,2}/\d{1,2}/\d{4}\s*$' THEN
        RETURN to_date(btrim(p), 'DD/MM/YYYY')::timestamptz;
    END IF;
    RETURN NULL;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$;
-- Typed sheet columns (H-OR-DB-018): a date-time column is the value itself; a date column gives midnight (as the text form did).
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_ts(p timestamptz)
RETURNS timestamptz LANGUAGE sql IMMUTABLE AS $$ SELECT p $$;
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_ts(p date)
RETURNS timestamptz LANGUAGE sql STABLE AS $$ SELECT p::timestamptz $$;
