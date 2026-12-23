-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_invoice_companion_backfill - one-off (and safe to repeat): makes the missing companion rows for invoices loaded before the fill trigger existed. Returns rows made.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_invoice_companion_backfill()
RETURNS integer
LANGUAGE plpgsql
AS $$
BEGIN
    RETURN latam.ufn_gpp_invoice_companion_add(ARRAY(SELECT s.id FROM latam.gp_invoice s
                                                         WHERE NOT EXISTS (SELECT 1 FROM latam.gp_invoice_app a WHERE a.sf_id = s.id)))
         + latam.ufn_sjo_invoice_companion_add(ARRAY(SELECT s.id FROM latam.sjo_invoice s
                                                         WHERE NOT EXISTS (SELECT 1 FROM latam.sjo_invoice_app a WHERE a.sf_id = s.id)))
         + latam.ufn_rospbu_invoice_companion_add(ARRAY(SELECT s.id FROM latam.rospbu_invoice s
                                                         WHERE NOT EXISTS (SELECT 1 FROM latam.rospbu_invoice_app a WHERE a.sf_id = s.id)));
END;
$$;
