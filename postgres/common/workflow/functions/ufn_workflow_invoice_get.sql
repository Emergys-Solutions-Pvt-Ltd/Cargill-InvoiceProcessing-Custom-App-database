-- =====================================================================
-- latam_v3.ufn_workflow_invoice_get - an invoice of the application as jsonb (to_jsonb of its row), optionally
-- locked FOR UPDATE. Table name comes only from latam_v3.app_applications.db_schema (checked: gpp / sjo / rospbu).
-- Errors: CA404 invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_invoice_get(p_application latam_v3.app_applications, p_invoice_id uuid, p_lock boolean DEFAULT false)
RETURNS jsonb
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice jsonb;
BEGIN
    EXECUTE format('SELECT to_jsonb(i) FROM latam_v3.%I i WHERE i.id = $1%s',
                   p_application.db_schema || '_invoices',
                   CASE WHEN p_lock THEN ' FOR UPDATE' ELSE '' END)
       INTO v_invoice USING p_invoice_id;
    IF v_invoice IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN v_invoice;
END;
$$;
