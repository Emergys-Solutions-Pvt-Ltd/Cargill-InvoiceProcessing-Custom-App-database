-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_field_errors - raise the collected field errors (jsonb {field: reason}) as CA400, in the format of the usp_*_invoice_update_fields
-- functions: message 'Cannot save: field (reason), ...' and DETAIL {"fieldErrors": {...}, "fieldErrorCodes": {...}}. Does nothing when there are none. (H-OR-DB-018)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_field_errors(p_err jsonb)
RETURNS void LANGUAGE plpgsql IMMUTABLE AS $$
BEGIN
    IF p_err IS NULL OR p_err = '{}'::jsonb THEN
        RETURN;
    END IF;
    RAISE EXCEPTION '%', (SELECT 'Cannot save: ' || string_agg(key || ' (' || value || ')', ', ' ORDER BY key) || '.' FROM jsonb_each_text(p_err))
          USING ERRCODE = 'CA400', DETAIL = latam.ufn_lf_field_error_detail(p_err)::text;   -- + fieldErrorCodes (H-OR-DB-019)
END;
$$;
