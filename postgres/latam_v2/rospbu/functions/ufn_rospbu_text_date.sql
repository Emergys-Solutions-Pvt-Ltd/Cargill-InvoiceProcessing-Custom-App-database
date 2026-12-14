-- =====================================================================
-- "LATAM_V2".ufn_rospbu_text_date - the Salesforce Date columns of rospbu_invoice are varchar(255):
-- text -> date for 'YYYY-MM-DD[...]' (ISO, as Salesforce exports it) or 'DD/MM/YYYY'; NULL for anything else.
-- Request:  p_text   Response: date or NULL
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_rospbu_text_date(p_text text)
RETURNS date
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v text := btrim(p_text);
BEGIN
    IF v ~ '^\d{4}-\d{2}-\d{2}' THEN
        RETURN left(v, 10)::date;
    ELSIF v ~ '^\d{1,2}/\d{1,2}/\d{4}$' THEN
        RETURN to_date(v, 'DD/MM/YYYY');
    END IF;
    RETURN NULL;
EXCEPTION
    WHEN invalid_datetime_format OR datetime_field_overflow THEN
        RETURN NULL;
END;
$$;
