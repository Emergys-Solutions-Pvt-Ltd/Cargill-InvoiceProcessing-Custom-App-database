-- GENERATED from common/invoices/templates/triggers/trg_{{T}}_audit.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- trg_sjo_invoices_audit - Audit History of SJO invoices: every insert / update / delete of latam_v3.sjo_invoices
-- is written to latam_v3.app_invoice_audit_log by latam_v3.ufn_invoice_audit_trigger (the app key 'sjo' is passed as the trigger argument).
-- Depends on: latam_v3.sjo_invoices, latam_v3.app_invoice_audit_log, latam_v3.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_sjo_invoices_audit
    AFTER INSERT OR UPDATE OR DELETE ON latam_v3.sjo_invoices
    FOR EACH ROW EXECUTE FUNCTION latam_v3.ufn_invoice_audit_trigger('sjo');
