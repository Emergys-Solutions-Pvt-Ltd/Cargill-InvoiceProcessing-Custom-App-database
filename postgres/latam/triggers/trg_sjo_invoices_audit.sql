-- GENERATED from tools/templates/triggers/trg_{{T}}_audit.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- trg_sjo_invoices_audit - Audit History of SJO invoices: every insert / update / delete of latam.sjo_invoices
-- is written to latam.app_invoice_audit_log by latam.ufn_invoice_audit_trigger (the app key 'sjo' is passed as the trigger argument).
-- Depends on: latam.sjo_invoices, latam.app_invoice_audit_log, latam.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_sjo_invoices_audit
    AFTER INSERT OR UPDATE OR DELETE ON latam.sjo_invoices
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_invoice_audit_trigger('sjo');
