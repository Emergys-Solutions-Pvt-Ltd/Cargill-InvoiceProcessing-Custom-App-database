-- =====================================================================
-- trg_{{T}}_audit - Audit History of {{APP}} invoices: every insert / update / delete of latam.{{T}}
-- is written to latam.app_invoice_audit_log by latam.ufn_invoice_audit_trigger (the app key '{{S}}' is passed as the trigger argument).
-- Depends on: latam.{{T}}, latam.app_invoice_audit_log, latam.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_{{T}}_audit
    AFTER INSERT OR UPDATE OR DELETE ON latam.{{T}}
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_invoice_audit_trigger('{{S}}');
