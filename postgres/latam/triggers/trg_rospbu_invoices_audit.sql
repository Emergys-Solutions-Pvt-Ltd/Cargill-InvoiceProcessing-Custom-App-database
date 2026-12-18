-- GENERATED from tools/templates/triggers/trg_{{T}}_audit.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- trg_rospbu_invoices_audit - Audit History of ROSPBU invoices: every insert / update / delete of latam.rospbu_invoices
-- is written to latam.app_invoice_audit_log by latam.ufn_invoice_audit_trigger (the app key 'rospbu' is passed as the trigger argument).
-- Depends on: latam.rospbu_invoices, latam.app_invoice_audit_log, latam.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_rospbu_invoices_audit
    AFTER INSERT OR UPDATE OR DELETE ON latam.rospbu_invoices
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_invoice_audit_trigger('rospbu');
