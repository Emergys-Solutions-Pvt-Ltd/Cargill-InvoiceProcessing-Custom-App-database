-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_invoice_companion_fill - AFTER INSERT statement trigger of the sheet invoice tables (gp_invoice / sjo_invoice / rospbu_invoice;
-- TG_ARGV[0] = gpp | sjo | rospbu): makes the companion row of every inserted invoice, so a Salesforce load needs nothing else.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_invoice_companion_fill()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    CASE TG_ARGV[0]
    WHEN 'gpp'    THEN PERFORM latam.ufn_gpp_invoice_companion_add(ARRAY(SELECT n.id FROM new_rows n));
    WHEN 'sjo'    THEN PERFORM latam.ufn_sjo_invoice_companion_add(ARRAY(SELECT n.id FROM new_rows n));
    WHEN 'rospbu' THEN PERFORM latam.ufn_rospbu_invoice_companion_add(ARRAY(SELECT n.id FROM new_rows n));
    END CASE;
    RETURN NULL;
END;
$$;
