-- =====================================================================
-- "LATAM_V2".ufn_sjo_as_date - text -> date for the SJO Salesforce date columns that LATAM_V2 stores as
-- varchar(255) (SJO_Fecha_de_la_factura__c, SJO_Fecha_de_recibido__c, ...). Accepts 'YYYY-MM-DD[...]' and
-- 'DD/MM/YYYY'; NULL for anything else (never raises).
-- Request:  p_text
-- Response: date | NULL
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_sjo_as_date(p_text text)
RETURNS date
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v text := btrim(p_text);
BEGIN
    IF v ~ '^\d{4}-\d{2}-\d{2}' THEN
        RETURN substr(v, 1, 10)::date;
    ELSIF v ~ '^\d{1,2}/\d{1,2}/\d{4}$' THEN
        RETURN to_date(v, 'DD/MM/YYYY');
    END IF;
    RETURN NULL;
EXCEPTION
    WHEN others THEN
        RETURN NULL;
END;
$$;
