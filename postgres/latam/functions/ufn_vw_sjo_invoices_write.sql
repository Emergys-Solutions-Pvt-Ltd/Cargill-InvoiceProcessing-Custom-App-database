-- =====================================================================
-- latam.ufn_vw_sjo_invoices_write - INSTEAD OF INSERT / UPDATE / DELETE trigger of latam.vw_sjo_invoices:
-- writes the Salesforce sheet columns (cast to their types; CA400 field errors for over-long values) and the companion columns,
-- then the invoice audit log (as the old audit trigger did).
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_vw_sjo_invoices_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_sf  text;
    v_old jsonb;
    v_err jsonb := '{}';
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM latam.sjo_invoice WHERE id = OLD.sf_id;
        PERFORM latam.ufn_invoice_audit_record('sjo', 'DELETE', to_jsonb(OLD), NULL);
        RETURN OLD;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF length(latam.ufn_lf_ref_text('process', NEW.process_id)) > 255 THEN v_err := v_err || jsonb_build_object('process_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('team', NEW.team_id)) > 255 THEN v_err := v_err || jsonb_build_object('team_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('country', NEW.country_id)) > 255 THEN v_err := v_err || jsonb_build_object('country_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('bu', NEW.business_unit_id)) > 255 THEN v_err := v_err || jsonb_build_object('business_unit_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('erp', NEW.erp_system_id)) > 255 THEN v_err := v_err || jsonb_build_object('erp_system_id', 'Too long (max 255 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
        v_sf := coalesce(NEW.sf_id, latam.ufn_lf_new_sf_id());
        INSERT INTO latam.sjo_invoice (id, name, sjo_id_fiscal__c, sjo_n_de_factura__c, sjo_fecha_de_la_factura__c, sjo_expiry_days__c, sjo_cuit_fecha_de_vencimiento_de_la_fact__c, sjo_settlement_number__c, sjo_moneda_de_la_factura__c, sjo_total_de_la_factura__c, sjo_subtotal__c, sjo_estado__c, sjo_fecha_de_recibido__c, sjo_subproceso__c, sjo_team__c, sjo_general_comments__c, sjo_pais__c, sjo_bu__c, sjo_erp__c, sjo_a_b_number__c, sjo_a_b_name__c, sjo_urgente__c, sjo_urgent_invoice__c, createddate, lastmodifieddate, sjo_tipo_de_registro__c, sjo_po_number__c, sjo_n_de_of__c, sjo_n_de_documento__c, sjo_usuario_bulkp__c, sjo_exception_comment__c, sjo_categoria_excepcion__c, pending_exception_comment__c, sjo_carpeta_de_onbase__c, sjo_categoria_rechazo__c, sjo_inst_pago__c, sjo_coding_completed__c, sjo_reject_reason__c, sjo_rfc_receptor__c, sjo_client_email__c, sjo_instruction__c, sjo_user__c, sjo_approver__c, sjo_tipo_de_documento__c, sjo_folio__c, sjo_approver_comments__c, sjo_empresa_receptora__c, sjo_forma_de_pago__c, sjo_metodo_de_pago__c, sjo_status_ap__c, sjo_json_request_body__c, sjo_of_approver1__c, sjo_plazo_de_pago_cuit__c, sjo_plazo_de_pago__c, sjo_po_completed__c, sjo_is_pending_exception__c, sjo_inst_de_pago__c)
        VALUES (v_sf, NEW.invoice_code::text,
                coalesce(latam.ufn_lf_vendor_sf_id('sjo', NEW.vendor_id), latam.ufn_lf_cuit_sf_id_req('sjo', NEW.id_fiscal, 'id_fiscal')),
                coalesce(NEW.invoice_1a::text, NEW.first_invoice_number::text),
                (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date,
                NEW.expiry_days::text || ' Days',
                (to_char(NEW.invoice_expiry_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::date,
                NEW.pre_settlement_number::text,
                NEW.currency_code::text,
                coalesce((NEW.amount::text)::numeric(18,2), (NEW.invoice_subtotal_with_tax::text)::numeric(18,2)),
                (NEW.invoice_subtotal::text)::numeric(18,2),
                NEW.status::text,
                (to_char(NEW.reception_date, 'YYYY-MM-DD'))::date,
                coalesce(latam.ufn_lf_ref_text('process', NEW.process_id), NEW.sub_process::text),
                latam.ufn_lf_ref_text('team', NEW.team_id),
                NEW.additional_info::text,
                latam.ufn_lf_ref_text('country', NEW.country_id),
                latam.ufn_lf_ref_text('bu', NEW.business_unit_id),
                latam.ufn_lf_ref_text('erp', NEW.erp_system_id),
                NEW.ab_number::text,
                NEW.ab_name::text,
                (CASE WHEN NEW.critical_vendor THEN 'true' WHEN NOT NEW.critical_vendor THEN 'false' END)::boolean,
                (CASE WHEN NEW.urgent_invoice THEN 'true' WHEN NOT NEW.urgent_invoice THEN 'false' END)::boolean,
                (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                NEW.record_type::text,
                NEW.po_number::text,
                (NEW.of_number::text)::numeric(18,0),
                NEW.numero_documento::text,
                latam.ufn_lf_user_ref(NEW.bu_user_id),
                NEW.exception_comment::text,
                NEW.exception_category::text,
                NEW.pending_exception_comment::text,
                NEW.onbase_folder::text,
                NEW.rejection_category::text,
                NEW.payment_instrument_cuit::text,
                (CASE WHEN NEW.coding_completed THEN 'true' WHEN NOT NEW.coding_completed THEN 'false' END)::boolean,
                NEW.reject_reason::text,
                NEW.rfc_receptor::text,
                NEW.client_email::text,
                NEW.instruction::text,
                latam.ufn_lf_user_ref(NEW.user_id),
                latam.ufn_lf_user_ref(NEW.approver_id),
                NEW.document_type::text,
                NEW.folio::text,
                NEW.approver_comments::text,
                NEW.receiving_company::text,
                (NEW.payment_form::text)::numeric(18,0),
                NEW.payment_method::text,
                NEW.status_ap::text,
                NEW.json_request_body::text,
                latam.ufn_lf_user_ref(NEW.of_approver_id),
                (NEW.payment_term_cuit::text)::numeric(18,0),
                (NEW.payment_term::text)::numeric(18,0),
                (CASE WHEN NEW.po_completed THEN 'true' WHEN NOT NEW.po_completed THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_pending_exception THEN 'true' WHEN NOT NEW.is_pending_exception THEN 'false' END)::boolean,
                NEW.payment_instrument::text);
        -- the companion row was made by the sheet table's fill trigger; now set the app values given by the caller
        UPDATE latam.sjo_invoice_app a SET
        id = coalesce(NEW.id, a.id),
        module_id = coalesce(NEW.module_id, a.module_id),
        origin_city_id = NEW.origin_city_id,
        destination_city_id = NEW.destination_city_id,
        team_id = coalesce(NEW.team_id, a.team_id),
        assigned_user_id = NEW.assigned_user_id,
        claim_number = NEW.claim_number,
        flow_turn_down = NEW.flow_turn_down,
        created_by = NEW.created_by,
        updated_by = NEW.updated_by,
        row_version = coalesce(NEW.row_version, 1),
        coding_user_id = NEW.coding_user_id
        WHERE a.sf_id = v_sf;
        SELECT * INTO NEW FROM latam.vw_sjo_invoices WHERE sf_id = v_sf;
        PERFORM latam.ufn_invoice_audit_record('sjo', 'INSERT', NULL, to_jsonb(NEW));
        RETURN NEW;
    END IF;

    -- UPDATE
        IF NEW.process_id IS DISTINCT FROM OLD.process_id AND length(latam.ufn_lf_ref_text('process', NEW.process_id)) > 255 THEN v_err := v_err || jsonb_build_object('process_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.team_id IS DISTINCT FROM OLD.team_id AND length(latam.ufn_lf_ref_text('team', NEW.team_id)) > 255 THEN v_err := v_err || jsonb_build_object('team_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.country_id IS DISTINCT FROM OLD.country_id AND length(latam.ufn_lf_ref_text('country', NEW.country_id)) > 255 THEN v_err := v_err || jsonb_build_object('country_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.business_unit_id IS DISTINCT FROM OLD.business_unit_id AND length(latam.ufn_lf_ref_text('bu', NEW.business_unit_id)) > 255 THEN v_err := v_err || jsonb_build_object('business_unit_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.erp_system_id IS DISTINCT FROM OLD.erp_system_id AND length(latam.ufn_lf_ref_text('erp', NEW.erp_system_id)) > 255 THEN v_err := v_err || jsonb_build_object('erp_system_id', 'Too long (max 255 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
    PERFORM latam.ufn_sjo_invoice_companion_add(ARRAY[OLD.sf_id]);
    UPDATE latam.sjo_invoice s SET
        name = CASE WHEN NEW.invoice_code IS DISTINCT FROM OLD.invoice_code THEN NEW.invoice_code::text ELSE s.name END,
        sjo_id_fiscal__c = CASE WHEN NEW.vendor_id IS DISTINCT FROM OLD.vendor_id THEN latam.ufn_lf_vendor_sf_id('sjo', NEW.vendor_id) WHEN NEW.id_fiscal IS DISTINCT FROM OLD.id_fiscal THEN latam.ufn_lf_cuit_sf_id_req('sjo', NEW.id_fiscal, 'id_fiscal') ELSE s.sjo_id_fiscal__c END,
        sjo_n_de_factura__c = CASE WHEN NEW.invoice_1a IS DISTINCT FROM OLD.invoice_1a THEN NEW.invoice_1a::text WHEN NEW.first_invoice_number IS DISTINCT FROM OLD.first_invoice_number THEN NEW.first_invoice_number::text ELSE s.sjo_n_de_factura__c END,
        sjo_fecha_de_la_factura__c = CASE WHEN NEW.invoice_date IS DISTINCT FROM OLD.invoice_date THEN (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date ELSE s.sjo_fecha_de_la_factura__c END,
        sjo_expiry_days__c = CASE WHEN NEW.expiry_days IS DISTINCT FROM OLD.expiry_days THEN NEW.expiry_days::text || ' Days' ELSE s.sjo_expiry_days__c END,
        sjo_cuit_fecha_de_vencimiento_de_la_fact__c = CASE WHEN NEW.invoice_expiry_date IS DISTINCT FROM OLD.invoice_expiry_date THEN (to_char(NEW.invoice_expiry_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::date ELSE s.sjo_cuit_fecha_de_vencimiento_de_la_fact__c END,
        sjo_settlement_number__c = CASE WHEN NEW.pre_settlement_number IS DISTINCT FROM OLD.pre_settlement_number THEN NEW.pre_settlement_number::text ELSE s.sjo_settlement_number__c END,
        sjo_moneda_de_la_factura__c = CASE WHEN NEW.currency_code IS DISTINCT FROM OLD.currency_code THEN NEW.currency_code::text ELSE s.sjo_moneda_de_la_factura__c END,
        sjo_total_de_la_factura__c = CASE WHEN NEW.amount IS DISTINCT FROM OLD.amount THEN (NEW.amount::text)::numeric(18,2) WHEN NEW.invoice_subtotal_with_tax IS DISTINCT FROM OLD.invoice_subtotal_with_tax THEN (NEW.invoice_subtotal_with_tax::text)::numeric(18,2) ELSE s.sjo_total_de_la_factura__c END,
        sjo_subtotal__c = CASE WHEN NEW.invoice_subtotal IS DISTINCT FROM OLD.invoice_subtotal THEN (NEW.invoice_subtotal::text)::numeric(18,2) ELSE s.sjo_subtotal__c END,
        sjo_estado__c = CASE WHEN NEW.status IS DISTINCT FROM OLD.status THEN NEW.status::text ELSE s.sjo_estado__c END,
        sjo_fecha_de_recibido__c = CASE WHEN NEW.reception_date IS DISTINCT FROM OLD.reception_date THEN (to_char(NEW.reception_date, 'YYYY-MM-DD'))::date ELSE s.sjo_fecha_de_recibido__c END,
        sjo_subproceso__c = CASE WHEN NEW.process_id IS DISTINCT FROM OLD.process_id THEN latam.ufn_lf_ref_text('process', NEW.process_id) WHEN NEW.sub_process IS DISTINCT FROM OLD.sub_process THEN NEW.sub_process::text ELSE s.sjo_subproceso__c END,
        sjo_team__c = CASE WHEN NEW.team_id IS DISTINCT FROM OLD.team_id THEN latam.ufn_lf_ref_text('team', NEW.team_id) ELSE s.sjo_team__c END,
        sjo_general_comments__c = CASE WHEN NEW.additional_info IS DISTINCT FROM OLD.additional_info THEN NEW.additional_info::text ELSE s.sjo_general_comments__c END,
        sjo_pais__c = CASE WHEN NEW.country_id IS DISTINCT FROM OLD.country_id THEN latam.ufn_lf_ref_text('country', NEW.country_id) ELSE s.sjo_pais__c END,
        sjo_bu__c = CASE WHEN NEW.business_unit_id IS DISTINCT FROM OLD.business_unit_id THEN latam.ufn_lf_ref_text('bu', NEW.business_unit_id) ELSE s.sjo_bu__c END,
        sjo_erp__c = CASE WHEN NEW.erp_system_id IS DISTINCT FROM OLD.erp_system_id THEN latam.ufn_lf_ref_text('erp', NEW.erp_system_id) ELSE s.sjo_erp__c END,
        sjo_a_b_number__c = CASE WHEN NEW.ab_number IS DISTINCT FROM OLD.ab_number THEN NEW.ab_number::text ELSE s.sjo_a_b_number__c END,
        sjo_a_b_name__c = CASE WHEN NEW.ab_name IS DISTINCT FROM OLD.ab_name THEN NEW.ab_name::text ELSE s.sjo_a_b_name__c END,
        sjo_urgente__c = CASE WHEN NEW.critical_vendor IS DISTINCT FROM OLD.critical_vendor THEN (CASE WHEN NEW.critical_vendor THEN 'true' WHEN NOT NEW.critical_vendor THEN 'false' END)::boolean ELSE s.sjo_urgente__c END,
        sjo_urgent_invoice__c = CASE WHEN NEW.urgent_invoice IS DISTINCT FROM OLD.urgent_invoice THEN (CASE WHEN NEW.urgent_invoice THEN 'true' WHEN NOT NEW.urgent_invoice THEN 'false' END)::boolean ELSE s.sjo_urgent_invoice__c END,
        createddate = CASE WHEN NEW.created_at IS DISTINCT FROM OLD.created_at THEN (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.createddate END,
        lastmodifieddate = CASE WHEN NEW.updated_at IS DISTINCT FROM OLD.updated_at THEN (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.lastmodifieddate END,
        sjo_tipo_de_registro__c = CASE WHEN NEW.record_type IS DISTINCT FROM OLD.record_type THEN NEW.record_type::text ELSE s.sjo_tipo_de_registro__c END,
        sjo_po_number__c = CASE WHEN NEW.po_number IS DISTINCT FROM OLD.po_number THEN NEW.po_number::text ELSE s.sjo_po_number__c END,
        sjo_n_de_of__c = CASE WHEN NEW.of_number IS DISTINCT FROM OLD.of_number THEN (NEW.of_number::text)::numeric(18,0) ELSE s.sjo_n_de_of__c END,
        sjo_n_de_documento__c = CASE WHEN NEW.numero_documento IS DISTINCT FROM OLD.numero_documento THEN NEW.numero_documento::text ELSE s.sjo_n_de_documento__c END,
        sjo_usuario_bulkp__c = CASE WHEN NEW.bu_user_id IS DISTINCT FROM OLD.bu_user_id THEN latam.ufn_lf_user_ref(NEW.bu_user_id) ELSE s.sjo_usuario_bulkp__c END,
        sjo_exception_comment__c = CASE WHEN NEW.exception_comment IS DISTINCT FROM OLD.exception_comment THEN NEW.exception_comment::text ELSE s.sjo_exception_comment__c END,
        sjo_categoria_excepcion__c = CASE WHEN NEW.exception_category IS DISTINCT FROM OLD.exception_category THEN NEW.exception_category::text ELSE s.sjo_categoria_excepcion__c END,
        pending_exception_comment__c = CASE WHEN NEW.pending_exception_comment IS DISTINCT FROM OLD.pending_exception_comment THEN NEW.pending_exception_comment::text ELSE s.pending_exception_comment__c END,
        sjo_carpeta_de_onbase__c = CASE WHEN NEW.onbase_folder IS DISTINCT FROM OLD.onbase_folder THEN NEW.onbase_folder::text ELSE s.sjo_carpeta_de_onbase__c END,
        sjo_categoria_rechazo__c = CASE WHEN NEW.rejection_category IS DISTINCT FROM OLD.rejection_category THEN NEW.rejection_category::text ELSE s.sjo_categoria_rechazo__c END,
        sjo_inst_pago__c = CASE WHEN NEW.payment_instrument_cuit IS DISTINCT FROM OLD.payment_instrument_cuit THEN NEW.payment_instrument_cuit::text ELSE s.sjo_inst_pago__c END,
        sjo_coding_completed__c = CASE WHEN NEW.coding_completed IS DISTINCT FROM OLD.coding_completed THEN (CASE WHEN NEW.coding_completed THEN 'true' WHEN NOT NEW.coding_completed THEN 'false' END)::boolean ELSE s.sjo_coding_completed__c END,
        sjo_reject_reason__c = CASE WHEN NEW.reject_reason IS DISTINCT FROM OLD.reject_reason THEN NEW.reject_reason::text ELSE s.sjo_reject_reason__c END,
        sjo_rfc_receptor__c = CASE WHEN NEW.rfc_receptor IS DISTINCT FROM OLD.rfc_receptor THEN NEW.rfc_receptor::text ELSE s.sjo_rfc_receptor__c END,
        sjo_client_email__c = CASE WHEN NEW.client_email IS DISTINCT FROM OLD.client_email THEN NEW.client_email::text ELSE s.sjo_client_email__c END,
        sjo_instruction__c = CASE WHEN NEW.instruction IS DISTINCT FROM OLD.instruction THEN NEW.instruction::text ELSE s.sjo_instruction__c END,
        sjo_user__c = CASE WHEN NEW.user_id IS DISTINCT FROM OLD.user_id THEN latam.ufn_lf_user_ref(NEW.user_id) ELSE s.sjo_user__c END,
        sjo_approver__c = CASE WHEN NEW.approver_id IS DISTINCT FROM OLD.approver_id THEN latam.ufn_lf_user_ref(NEW.approver_id) ELSE s.sjo_approver__c END,
        sjo_tipo_de_documento__c = CASE WHEN NEW.document_type IS DISTINCT FROM OLD.document_type THEN NEW.document_type::text ELSE s.sjo_tipo_de_documento__c END,
        sjo_folio__c = CASE WHEN NEW.folio IS DISTINCT FROM OLD.folio THEN NEW.folio::text ELSE s.sjo_folio__c END,
        sjo_approver_comments__c = CASE WHEN NEW.approver_comments IS DISTINCT FROM OLD.approver_comments THEN NEW.approver_comments::text ELSE s.sjo_approver_comments__c END,
        sjo_empresa_receptora__c = CASE WHEN NEW.receiving_company IS DISTINCT FROM OLD.receiving_company THEN NEW.receiving_company::text ELSE s.sjo_empresa_receptora__c END,
        sjo_forma_de_pago__c = CASE WHEN NEW.payment_form IS DISTINCT FROM OLD.payment_form THEN (NEW.payment_form::text)::numeric(18,0) ELSE s.sjo_forma_de_pago__c END,
        sjo_metodo_de_pago__c = CASE WHEN NEW.payment_method IS DISTINCT FROM OLD.payment_method THEN NEW.payment_method::text ELSE s.sjo_metodo_de_pago__c END,
        sjo_status_ap__c = CASE WHEN NEW.status_ap IS DISTINCT FROM OLD.status_ap THEN NEW.status_ap::text ELSE s.sjo_status_ap__c END,
        sjo_json_request_body__c = CASE WHEN NEW.json_request_body IS DISTINCT FROM OLD.json_request_body THEN NEW.json_request_body::text ELSE s.sjo_json_request_body__c END,
        sjo_of_approver1__c = CASE WHEN NEW.of_approver_id IS DISTINCT FROM OLD.of_approver_id THEN latam.ufn_lf_user_ref(NEW.of_approver_id) ELSE s.sjo_of_approver1__c END,
        sjo_plazo_de_pago_cuit__c = CASE WHEN NEW.payment_term_cuit IS DISTINCT FROM OLD.payment_term_cuit THEN (NEW.payment_term_cuit::text)::numeric(18,0) ELSE s.sjo_plazo_de_pago_cuit__c END,
        sjo_plazo_de_pago__c = CASE WHEN NEW.payment_term IS DISTINCT FROM OLD.payment_term THEN (NEW.payment_term::text)::numeric(18,0) ELSE s.sjo_plazo_de_pago__c END,
        sjo_po_completed__c = CASE WHEN NEW.po_completed IS DISTINCT FROM OLD.po_completed THEN (CASE WHEN NEW.po_completed THEN 'true' WHEN NOT NEW.po_completed THEN 'false' END)::boolean ELSE s.sjo_po_completed__c END,
        sjo_is_pending_exception__c = CASE WHEN NEW.is_pending_exception IS DISTINCT FROM OLD.is_pending_exception THEN (CASE WHEN NEW.is_pending_exception THEN 'true' WHEN NOT NEW.is_pending_exception THEN 'false' END)::boolean ELSE s.sjo_is_pending_exception__c END,
        sjo_inst_de_pago__c = CASE WHEN NEW.payment_instrument IS DISTINCT FROM OLD.payment_instrument THEN NEW.payment_instrument::text ELSE s.sjo_inst_de_pago__c END
    WHERE s.id = OLD.sf_id;
    UPDATE latam.sjo_invoice_app a SET
        module_id = CASE WHEN NEW.module_id IS DISTINCT FROM OLD.module_id THEN NEW.module_id ELSE a.module_id END,
        origin_city_id = CASE WHEN NEW.origin_city_id IS DISTINCT FROM OLD.origin_city_id THEN NEW.origin_city_id ELSE a.origin_city_id END,
        destination_city_id = CASE WHEN NEW.destination_city_id IS DISTINCT FROM OLD.destination_city_id THEN NEW.destination_city_id ELSE a.destination_city_id END,
        team_id = CASE WHEN NEW.team_id IS DISTINCT FROM OLD.team_id THEN NEW.team_id ELSE a.team_id END,
        assigned_user_id = CASE WHEN NEW.assigned_user_id IS DISTINCT FROM OLD.assigned_user_id THEN NEW.assigned_user_id ELSE a.assigned_user_id END,
        claim_number = CASE WHEN NEW.claim_number IS DISTINCT FROM OLD.claim_number THEN NEW.claim_number ELSE a.claim_number END,
        flow_turn_down = CASE WHEN NEW.flow_turn_down IS DISTINCT FROM OLD.flow_turn_down THEN NEW.flow_turn_down ELSE a.flow_turn_down END,
        created_by = CASE WHEN NEW.created_by IS DISTINCT FROM OLD.created_by THEN NEW.created_by ELSE a.created_by END,
        updated_by = CASE WHEN NEW.updated_by IS DISTINCT FROM OLD.updated_by THEN NEW.updated_by ELSE a.updated_by END,
        row_version = CASE WHEN NEW.row_version IS DISTINCT FROM OLD.row_version THEN NEW.row_version ELSE a.row_version END,
        coding_user_id = CASE WHEN NEW.coding_user_id IS DISTINCT FROM OLD.coding_user_id THEN NEW.coding_user_id ELSE a.coding_user_id END,
        updated_at = now()
    WHERE a.sf_id = OLD.sf_id;
    v_old := to_jsonb(OLD);
    SELECT * INTO NEW FROM latam.vw_sjo_invoices WHERE sf_id = OLD.sf_id;
    PERFORM latam.ufn_invoice_audit_record('sjo', 'UPDATE', v_old, to_jsonb(NEW));
    RETURN NEW;
END;
$$;
