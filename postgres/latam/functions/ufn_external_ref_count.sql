-- =====================================================================
-- latam.ufn_external_ref_count - invoices imported by one integration, across every app's
-- latam.<db_schema>_invoice_external_refs (apps from latam.app_applications.db_schema).
-- Used by: usp_integration_summary
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_external_ref_count(p_integration_id uuid)
RETURNS integer
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_schema    text;
    v_n         integer;
    v_total     integer := 0;
BEGIN
    FOR v_schema IN SELECT DISTINCT db_schema FROM latam.app_applications WHERE db_schema IS NOT NULL
    LOOP
        EXECUTE format('SELECT count(*)::integer FROM latam.%I WHERE integration_id = $1', 'vw_' || v_schema || '_invoice_external_refs')
            INTO v_n USING p_integration_id;
        v_total := v_total + v_n;
    END LOOP;
    RETURN v_total;
END;
$$;
