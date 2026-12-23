-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_try_date - text -> date: 'YYYY-MM-DD' (also the date part of an ISO date-time) or 'DD/MM/YYYY'; NULL when not a valid date.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_date(p text)
RETURNS date LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF p ~ '^\s*\d{4}-\d{2}-\d{2}' THEN
        RETURN to_date(substring(btrim(p) from 1 for 10), 'YYYY-MM-DD');
    ELSIF p ~ '^\s*\d{1,2}/\d{1,2}/\d{4}\s*$' THEN
        RETURN to_date(btrim(p), 'DD/MM/YYYY');
    END IF;
    RETURN NULL;
EXCEPTION WHEN OTHERS THEN
    RETURN NULL;
END;
$$;
-- Typed sheet columns (H-OR-DB-018): a date column is the value itself; a date-time column gives its date (UTC, as the text form did).
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_date(p date)
RETURNS date LANGUAGE sql IMMUTABLE AS $$ SELECT p $$;
CREATE OR REPLACE FUNCTION latam.ufn_lf_try_date(p timestamptz)
RETURNS date LANGUAGE sql IMMUTABLE AS $$ SELECT (p AT TIME ZONE 'UTC')::date $$;
