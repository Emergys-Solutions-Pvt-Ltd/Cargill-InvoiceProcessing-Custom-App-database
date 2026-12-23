-- =====================================================================
-- latam compatibility layer: helper functions, then the compat views, their write functions and INSTEAD OF triggers.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================

\ir ufn_lf_try_uuid.sql
\ir ufn_lf_try_bool.sql
\ir ufn_lf_try_numeric.sql
\ir ufn_lf_try_date.sql
\ir ufn_lf_try_ts.sql
\ir ufn_lf_try_jsonb.sql
\ir ufn_lf_text_uuid.sql
\ir ufn_lf_new_sf_id.sql
\ir ufn_app_user_sf_id_fill.sql
\ir ufn_lf_user_id.sql
\ir ufn_lf_user_ref.sql
\ir ufn_lf_ref_id.sql
\ir ufn_lf_ref_text.sql
\ir ufn_lf_team_id.sql
\ir ufn_lf_vendor_sf_id.sql
\ir ufn_lf_invoice_sf_id.sql
\ir ufn_lf_cuit_sf_id.sql
\ir ufn_lf_cuit_sf_id_req.sql
\ir ufn_lf_field_error_detail.sql
\ir ufn_lf_field_errors.sql
\ir ufn_invoice_audit_record.sql
\ir ufn_gpp_invoice_companion_add.sql
\ir ufn_sjo_invoice_companion_add.sql
\ir ufn_rospbu_invoice_companion_add.sql
\ir ufn_invoice_companion_fill.sql
\ir ufn_invoice_companion_backfill.sql
\ir ../views/vw_gpp_invoices.sql
\ir ../functions/ufn_vw_gpp_invoices_write.sql
CREATE TRIGGER trg_vw_gpp_invoices_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_gpp_invoices
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_gpp_invoices_write();
\ir ../views/vw_gpp_invoice_external_refs.sql
CREATE TRIGGER trg_vw_gpp_invoice_external_refs_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_gpp_invoice_external_refs
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_gpp_invoice_external_refs_write();
\ir ../views/vw_gpp_invoice_source_emails.sql
\ir ../views/vw_gpp_invoice_line_items.sql
\ir ../views/vw_sjo_invoices.sql
\ir ../functions/ufn_vw_sjo_invoices_write.sql
CREATE TRIGGER trg_vw_sjo_invoices_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_sjo_invoices
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_sjo_invoices_write();
\ir ../views/vw_sjo_invoice_external_refs.sql
CREATE TRIGGER trg_vw_sjo_invoice_external_refs_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_sjo_invoice_external_refs
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_sjo_invoice_external_refs_write();
\ir ../views/vw_sjo_invoice_source_emails.sql
\ir ../views/vw_sjo_invoice_line_items.sql
\ir ../views/vw_rospbu_invoices.sql
\ir ../functions/ufn_vw_rospbu_invoices_write.sql
CREATE TRIGGER trg_vw_rospbu_invoices_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_rospbu_invoices
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_rospbu_invoices_write();
\ir ../views/vw_rospbu_invoice_external_refs.sql
CREATE TRIGGER trg_vw_rospbu_invoice_external_refs_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_rospbu_invoice_external_refs
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_rospbu_invoice_external_refs_write();
\ir ../views/vw_rospbu_invoice_source_emails.sql
\ir ../views/vw_rospbu_invoice_line_items.sql
\ir ../views/vw_gpp_vendors.sql
CREATE TRIGGER trg_vw_gpp_vendors_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_gpp_vendors
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_gpp_vendors_write();
\ir ../views/vw_sjo_vendors.sql
CREATE TRIGGER trg_vw_sjo_vendors_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_sjo_vendors
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_sjo_vendors_write();
\ir ../views/vw_rospbu_vendors.sql
CREATE TRIGGER trg_vw_rospbu_vendors_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_rospbu_vendors
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_rospbu_vendors_write();
\ir ../views/vw_gpp_invoice_ccpps.sql
CREATE TRIGGER trg_vw_gpp_invoice_ccpps_write INSTEAD OF INSERT OR UPDATE OR DELETE ON latam.vw_gpp_invoice_ccpps
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_vw_gpp_invoice_ccpps_write();
\ir ../views/vw_gpp_po_numbers.sql
\ir ../views/vw_gpp_po_imputations.sql
