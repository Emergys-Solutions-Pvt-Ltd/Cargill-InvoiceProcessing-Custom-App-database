-- =====================================================================
-- latam.ufn_workflow_invoice_get - an invoice of the application as jsonb (to_jsonb of its row), optionally
-- locked FOR UPDATE. Table name comes only from latam.app_applications.db_schema (checked: gpp / sjo / rospbu).
-- Errors: CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_workflow_invoice_get(p_application latam.app_applications, p_invoice_id uuid, p_lock boolean DEFAULT false)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice jsonb;
BEGIN
    IF p_lock THEN   -- latam: lock the companion row (FOR UPDATE is not allowed on the compat view's outer join)
        EXECUTE format('SELECT 1 FROM latam.%I WHERE id = $1 FOR UPDATE',
                       CASE p_application.db_schema WHEN 'gpp' THEN 'gp_invoice_app' WHEN 'sjo' THEN 'sjo_invoice_app' WHEN 'rospbu' THEN 'rospbu_invoice_app' END)
           USING p_invoice_id;
    END IF;
    EXECUTE format('SELECT to_jsonb(i) FROM latam.%I i WHERE i.id = $1', 'vw_' || p_application.db_schema || '_invoices')
       INTO v_invoice USING p_invoice_id;
    IF v_invoice IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN v_invoice;
END;
$$;
