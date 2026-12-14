-- =====================================================================
-- trg_{{T}}_audit - Audit History of {{APP}} invoices: every insert / update / delete of latam_v3.{{T}}
-- is written to latam_v3.app_invoice_audit_log by latam_v3.ufn_invoice_audit_trigger (the app key '{{S}}' is passed as the trigger argument).
-- Depends on: latam_v3.{{T}}, latam_v3.app_invoice_audit_log, latam_v3.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE TRIGGER trg_{{T}}_audit
    AFTER INSERT OR UPDATE OR DELETE ON latam_v3.{{T}}
    FOR EACH ROW EXECUTE FUNCTION latam_v3.ufn_invoice_audit_trigger('{{S}}');
