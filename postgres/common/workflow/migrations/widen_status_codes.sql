-- =====================================================================
-- One-time: widen status codes from varchar(20) to varchar(60) (phase 1 decision D1)
-- BRD status values are up to 32 characters (e.g. "Pending Financial Order Creation").
-- Runs AFTER the deploy's drop block, because vw_invoice_summary depends on the invoice status
-- columns and blocks ALTER TYPE while it exists. No-op once widened.
-- =====================================================================
DO $$
DECLARE r record;
BEGIN
    IF (SELECT character_maximum_length FROM information_schema.columns
        WHERE table_schema = 'app' AND table_name = 'statuses' AND column_name = 'code') < 60 THEN
        ALTER TABLE app.statuses ALTER COLUMN code TYPE varchar(60);
    END IF;
    FOR r IN SELECT table_schema, table_name FROM information_schema.columns
             WHERE (table_schema, table_name) IN (('gpp', 'gpp_invoices'), ('sjo', 'sjo_invoices'), ('rospbu', 'rospbu_invoices'))
               AND column_name = 'status' AND character_maximum_length < 60
    LOOP
        EXECUTE format('ALTER TABLE %I.%I ALTER COLUMN status TYPE varchar(60)', r.table_schema, r.table_name);
    END LOOP;
END $$;
