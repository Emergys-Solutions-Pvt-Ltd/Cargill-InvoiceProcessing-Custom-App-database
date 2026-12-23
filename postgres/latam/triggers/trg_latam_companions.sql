-- latam: HAND-WRITTEN
-- =====================================================================
-- Companion fill triggers on the Salesforce sheet invoice tables (statement level, one INSERT of many rows = one call).
-- =====================================================================
DROP TRIGGER IF EXISTS trg_gp_invoice_companion ON latam.gp_invoice;
DROP TRIGGER IF EXISTS trg_sjo_invoice_companion ON latam.sjo_invoice;
DROP TRIGGER IF EXISTS trg_rospbu_invoice_companion ON latam.rospbu_invoice;
CREATE TRIGGER trg_gp_invoice_companion AFTER INSERT ON latam.gp_invoice
    REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION latam.ufn_invoice_companion_fill('gpp');
CREATE TRIGGER trg_sjo_invoice_companion AFTER INSERT ON latam.sjo_invoice
    REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION latam.ufn_invoice_companion_fill('sjo');
CREATE TRIGGER trg_rospbu_invoice_companion AFTER INSERT ON latam.rospbu_invoice
    REFERENCING NEW TABLE AS new_rows FOR EACH STATEMENT EXECUTE FUNCTION latam.ufn_invoice_companion_fill('rospbu');
