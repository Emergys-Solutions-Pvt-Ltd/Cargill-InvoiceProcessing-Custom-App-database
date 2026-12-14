-- =====================================================================
-- "LATAM_V2".ufn_gp_to_date - a GP Salesforce Date / Date-Time value stored as text (varchar 255 in gp_invoice)
-- -> date. Takes the leading 'YYYY-MM-DD' (the calendar date as Salesforce wrote it, no time-zone shift);
-- NULL when the text is empty or not a valid date.
-- Request:  p_value text   Response: date
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_gp_to_date(p_value text)
RETURNS date
LANGUAGE plpgsql
IMMUTABLE
AS $$
BEGIN
    IF p_value ~ '^\s*\d{4}-\d{2}-\d{2}' THEN
        RETURN substr(btrim(p_value), 1, 10)::date;
    END IF;
    RETURN NULL;
EXCEPTION
    WHEN others THEN RETURN NULL;
END;
$$;
