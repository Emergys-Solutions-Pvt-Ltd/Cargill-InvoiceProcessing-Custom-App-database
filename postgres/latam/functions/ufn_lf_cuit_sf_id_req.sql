-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_cuit_sf_id_req - as ufn_lf_cuit_sf_id, but a CUIT / ID Fiscal that matches no CUIT row is a CA400 field error
-- (key p_field, reason 'No vendor with this CUIT', as GP); NULL / blank stays NULL. User decision 2026-12-22 (H-OR-DB-018, decision 4).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_cuit_sf_id_req(p_app text, p text, p_field text)
RETURNS text LANGUAGE plpgsql STABLE AS $$
DECLARE
    v_id text;
BEGIN
    IF nullif(btrim(p), '') IS NULL THEN
        RETURN NULL;
    END IF;
    v_id := latam.ufn_lf_cuit_sf_id(p_app, p);
    IF v_id IS NULL THEN
        PERFORM latam.ufn_lf_field_errors(jsonb_build_object(p_field, 'No vendor with this CUIT'));
    END IF;
    RETURN v_id;
END;
$$;
