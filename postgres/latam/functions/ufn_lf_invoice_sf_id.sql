-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_invoice_sf_id - app invoice id (uuid) -> Salesforce Id of the invoice (companion table).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_invoice_sf_id(p_app text, p uuid)
RETURNS text LANGUAGE sql STABLE AS $$
    SELECT CASE p_app
        WHEN 'gpp'    THEN (SELECT a.sf_id FROM latam.gp_invoice_app a WHERE a.id = p)
        WHEN 'sjo'    THEN (SELECT a.sf_id FROM latam.sjo_invoice_app a WHERE a.id = p)
        WHEN 'rospbu' THEN (SELECT a.sf_id FROM latam.rospbu_invoice_app a WHERE a.id = p)
    END
$$;
