-- =====================================================================
-- latam.ufn_vw_rospbu_invoices_write - INSTEAD OF INSERT / UPDATE / DELETE trigger of latam.vw_rospbu_invoices:
-- writes the Salesforce sheet columns (cast to their types; CA400 field errors for over-long values) and the companion columns,
-- then the invoice audit log (as the old audit trigger did).
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_vw_rospbu_invoices_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_sf  text;
    v_old jsonb;
    v_err jsonb := '{}';
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM latam.rospbu_invoice WHERE id = OLD.sf_id;
        PERFORM latam.ufn_invoice_audit_record('rospbu', 'DELETE', to_jsonb(OLD), NULL);
        RETURN OLD;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF length(latam.ufn_lf_ref_text('team', NEW.team_id)) > 255 THEN v_err := v_err || jsonb_build_object('team_id', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.additional_info::text) > 255 THEN v_err := v_err || jsonb_build_object('additional_info', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('country', NEW.country_id)) > 255 THEN v_err := v_err || jsonb_build_object('country_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('bu', NEW.business_unit_id)) > 255 THEN v_err := v_err || jsonb_build_object('business_unit_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('erp', NEW.erp_system_id)) > 255 THEN v_err := v_err || jsonb_build_object('erp_system_id', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.cantidad::text) > 255 THEN v_err := v_err || jsonb_build_object('cantidad', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.exempt_amount::text) > 255 THEN v_err := v_err || jsonb_build_object('exempt_amount', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.discount_amount::text) > 255 THEN v_err := v_err || jsonb_build_object('discount_amount', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.benef_alternativo_name::text) > 255 THEN v_err := v_err || jsonb_build_object('benef_alternativo_name', 'Too long (max 255 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
        v_sf := coalesce(NEW.sf_id, latam.ufn_lf_new_sf_id());
        INSERT INTO latam.rospbu_invoice (id, name, rospbu_id_fiscal__c, rospbu_n_de_factura__c, rospbu_fecha_de_la_factura__c, rospbu_expiry_days__c, rospb_fecha_de_vencimiento_de_la_factura__c, rospbu_settlement_number__c, rospbu_moneda_de_la_factura__c, rospbu_total_de_la_factura__c, rospbu_subtotal__c, rospbu_estado__c, rospbu_fecha_de_recibido__c, rospbu_team__c, bmcrf_inv_adicional_info__c, rospbu_pais__c, rospbu_bu__c, rospbu_erp__c, rospbu_withholding__c, bmcrf_inv_codigo_imputaci_n__c, bmcrf_inv_nro_ar__c, bmcrf_inv_cantidad__c, bmcrf_inv_producto__c, bmcrf_inv_np__c, bmcrf_inv_n_de_remito__c, bmcrf_inv_filial__c, bmcrf_inv_n_mero_de_documento__c, rospbu_general_comments__c, centro_emisor__c, fecha_de_vencimiento__c, bmcrf_inv_n_de_oc__c, instrumento_de_pago__c, timbrado__c, bmcrf_inv_bp_number__c, bmcrf_inv_n_mero_de_liquidaci_n__c, bmcrf_inv_branch_plant__c, createddate, lastmodifieddate, rospbu_urgente__c, rospbu_isexception__c, rospbu_is_pending_exception__c, rospbu_contiene_iva__c, rospbu_anticipo__c, rospbu_usuario_bu__c, rospbu_user__c, rospbu_approver__c, rospbu_a_b_number__c, rospbu_cuit_ab_number__c, rospbu_client_email__c, rospbu_email_subject__c, rospbu_empresa_receptora__c, rospbu_id_solicitud_de_servicio__c, bmcrf_cuenta_contable__c, rospbu_cod_autorizacion__c, rospbu_cod_control__c, rospbu_number_anticipo__c, rospbu_importe_valor_exento__c, rospbu_importe_valor_descuento__c, rospbu_exception_comment__c, rospbu_pending_exception_comment__c, rospbu_approver_comments__c, rospbu_reject_reason__c, rospbu_tipo_de_registro__c, rospbu_categoria_excepcion__c, rospbu_categoria_rechazo__c, rospbu_tipo_de_documento__c, rospbu_subproceso__c, rospbu_n_de_of__c, rospbu_of_approver1__c, rospbu_of_approver2__c, rospbu_of_approver3__c, rospbu_of_approver4__c, rospbu_of_approver5__c, rospbu_of_approver6__c, rospbu_of_approver7__c, rospbu_of_approver8__c, rospbu_of_approver9__c, rospbu_of_approver10__c, rospbu_benef_alternativo__c, rospbu_benef_alternativo_name__c, rospbu_plazo_de_pago_cuit__c)
        VALUES (v_sf, NEW.invoice_code::text,
                latam.ufn_lf_vendor_sf_id('rospbu', NEW.vendor_id),
                NEW.first_invoice_number::text,
                (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date,
                NEW.expiry_days::text || ' Days',
                (to_char(NEW.invoice_expiry_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::date,
                NEW.pre_settlement_number::text,
                NEW.currency_code::text,
                coalesce((NEW.amount::text)::numeric(18,2), (NEW.invoice_subtotal_with_tax::text)::numeric(18,2)),
                (NEW.invoice_subtotal::text)::numeric(18,2),
                NEW.status::text,
                (to_char(NEW.reception_date, 'YYYY-MM-DD'))::date,
                latam.ufn_lf_ref_text('team', NEW.team_id),
                NEW.additional_info::text,
                latam.ufn_lf_ref_text('country', NEW.country_id),
                latam.ufn_lf_ref_text('bu', NEW.business_unit_id),
                latam.ufn_lf_ref_text('erp', NEW.erp_system_id),
                NEW.retencion::text,
                NEW.codigo_imputacion::text,
                NEW.nro_ar::text,
                NEW.cantidad::text,
                NEW.producto::text,
                NEW.np::text,
                NEW.nro_remito::text,
                NEW.filial::text,
                NEW.numero_documento::text,
                NEW.general_comment::text,
                NEW.centro_emisor::text,
                to_char(NEW.due_date, 'YYYY-MM-DD'),
                NEW.po_number::text,
                NEW.instrumento_pago::text,
                NEW.timbrado::text,
                NEW.bp_number::text,
                NEW.numero_liquidacion::text,
                NEW.branch_plant::text,
                (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (CASE WHEN NEW.urgent THEN 'true' WHEN NOT NEW.urgent THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_exception THEN 'true' WHEN NOT NEW.is_exception THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_pending_exception THEN 'true' WHEN NOT NEW.is_pending_exception THEN 'false' END)::boolean,
                CASE WHEN NEW.contains_vat THEN 'true' WHEN NOT NEW.contains_vat THEN 'false' END,
                CASE WHEN NEW.advance_payment THEN 'true' WHEN NOT NEW.advance_payment THEN 'false' END,
                latam.ufn_lf_user_ref(NEW.bu_user_id),
                latam.ufn_lf_user_ref(NEW.user_id),
                latam.ufn_lf_user_ref(NEW.approver_id),
                NEW.ab_number::text,
                NEW.cuit_ab_number::text,
                NEW.client_email::text,
                NEW.email_subject::text,
                NEW.receiving_company::text,
                NEW.service_request_id::text,
                NEW.accounting_account::text,
                NEW.authorization_code::text,
                NEW.control_code::text,
                NEW.advance_number::text,
                NEW.exempt_amount::text,
                NEW.discount_amount::text,
                NEW.exception_comment::text,
                NEW.pending_exception_comment::text,
                NEW.approver_comments::text,
                NEW.reject_reason::text,
                NEW.record_type::text,
                NEW.exception_category::text,
                NEW.rejection_category::text,
                NEW.document_type::text,
                NEW.sub_process::text,
                (NEW.of_number::text)::numeric(18,0),
                latam.ufn_lf_user_ref(NEW.of_approver_1_id),
                latam.ufn_lf_user_ref(NEW.of_approver_2_id),
                latam.ufn_lf_user_ref(NEW.of_approver_3_id),
                latam.ufn_lf_user_ref(NEW.of_approver_4_id),
                latam.ufn_lf_user_ref(NEW.of_approver_5_id),
                latam.ufn_lf_user_ref(NEW.of_approver_6_id),
                latam.ufn_lf_user_ref(NEW.of_approver_7_id),
                latam.ufn_lf_user_ref(NEW.of_approver_8_id),
                latam.ufn_lf_user_ref(NEW.of_approver_9_id),
                latam.ufn_lf_user_ref(NEW.of_approver_10_id),
                NEW.benef_alternativo::text,
                NEW.benef_alternativo_name::text,
                (NEW.payment_term::text)::numeric(18,0));
        -- the companion row was made by the sheet table's fill trigger; now set the app values given by the caller
        UPDATE latam.rospbu_invoice_app a SET
        id = coalesce(NEW.id, a.id),
        module_id = coalesce(NEW.module_id, a.module_id),
        process_id = NEW.process_id,
        origin_city_id = NEW.origin_city_id,
        destination_city_id = NEW.destination_city_id,
        team_id = coalesce(NEW.team_id, a.team_id),
        assigned_user_id = NEW.assigned_user_id,
        claim_number = NEW.claim_number,
        created_by = NEW.created_by,
        updated_by = NEW.updated_by,
        row_version = coalesce(NEW.row_version, 1),
        coding_user_id = NEW.coding_user_id,
        flow_turn_down = NEW.flow_turn_down
        WHERE a.sf_id = v_sf;
        SELECT * INTO NEW FROM latam.vw_rospbu_invoices WHERE sf_id = v_sf;
        PERFORM latam.ufn_invoice_audit_record('rospbu', 'INSERT', NULL, to_jsonb(NEW));
        RETURN NEW;
    END IF;

    -- UPDATE
        IF NEW.team_id IS DISTINCT FROM OLD.team_id AND length(latam.ufn_lf_ref_text('team', NEW.team_id)) > 255 THEN v_err := v_err || jsonb_build_object('team_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.additional_info IS DISTINCT FROM OLD.additional_info AND length(NEW.additional_info::text) > 255 THEN v_err := v_err || jsonb_build_object('additional_info', 'Too long (max 255 characters)'); END IF;
        IF NEW.country_id IS DISTINCT FROM OLD.country_id AND length(latam.ufn_lf_ref_text('country', NEW.country_id)) > 255 THEN v_err := v_err || jsonb_build_object('country_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.business_unit_id IS DISTINCT FROM OLD.business_unit_id AND length(latam.ufn_lf_ref_text('bu', NEW.business_unit_id)) > 255 THEN v_err := v_err || jsonb_build_object('business_unit_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.erp_system_id IS DISTINCT FROM OLD.erp_system_id AND length(latam.ufn_lf_ref_text('erp', NEW.erp_system_id)) > 255 THEN v_err := v_err || jsonb_build_object('erp_system_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.cantidad IS DISTINCT FROM OLD.cantidad AND length(NEW.cantidad::text) > 255 THEN v_err := v_err || jsonb_build_object('cantidad', 'Too long (max 255 characters)'); END IF;
        IF NEW.exempt_amount IS DISTINCT FROM OLD.exempt_amount AND length(NEW.exempt_amount::text) > 255 THEN v_err := v_err || jsonb_build_object('exempt_amount', 'Too long (max 255 characters)'); END IF;
        IF NEW.discount_amount IS DISTINCT FROM OLD.discount_amount AND length(NEW.discount_amount::text) > 255 THEN v_err := v_err || jsonb_build_object('discount_amount', 'Too long (max 255 characters)'); END IF;
        IF NEW.benef_alternativo_name IS DISTINCT FROM OLD.benef_alternativo_name AND length(NEW.benef_alternativo_name::text) > 255 THEN v_err := v_err || jsonb_build_object('benef_alternativo_name', 'Too long (max 255 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
    PERFORM latam.ufn_rospbu_invoice_companion_add(ARRAY[OLD.sf_id]);
    UPDATE latam.rospbu_invoice s SET
        name = CASE WHEN NEW.invoice_code IS DISTINCT FROM OLD.invoice_code THEN NEW.invoice_code::text ELSE s.name END,
        rospbu_id_fiscal__c = CASE WHEN NEW.vendor_id IS DISTINCT FROM OLD.vendor_id THEN latam.ufn_lf_vendor_sf_id('rospbu', NEW.vendor_id) ELSE s.rospbu_id_fiscal__c END,
        rospbu_n_de_factura__c = CASE WHEN NEW.first_invoice_number IS DISTINCT FROM OLD.first_invoice_number THEN NEW.first_invoice_number::text ELSE s.rospbu_n_de_factura__c END,
        rospbu_fecha_de_la_factura__c = CASE WHEN NEW.invoice_date IS DISTINCT FROM OLD.invoice_date THEN (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date ELSE s.rospbu_fecha_de_la_factura__c END,
        rospbu_expiry_days__c = CASE WHEN NEW.expiry_days IS DISTINCT FROM OLD.expiry_days THEN NEW.expiry_days::text || ' Days' ELSE s.rospbu_expiry_days__c END,
        rospb_fecha_de_vencimiento_de_la_factura__c = CASE WHEN NEW.invoice_expiry_date IS DISTINCT FROM OLD.invoice_expiry_date THEN (to_char(NEW.invoice_expiry_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::date ELSE s.rospb_fecha_de_vencimiento_de_la_factura__c END,
        rospbu_settlement_number__c = CASE WHEN NEW.pre_settlement_number IS DISTINCT FROM OLD.pre_settlement_number THEN NEW.pre_settlement_number::text ELSE s.rospbu_settlement_number__c END,
        rospbu_moneda_de_la_factura__c = CASE WHEN NEW.currency_code IS DISTINCT FROM OLD.currency_code THEN NEW.currency_code::text ELSE s.rospbu_moneda_de_la_factura__c END,
        rospbu_total_de_la_factura__c = CASE WHEN NEW.amount IS DISTINCT FROM OLD.amount THEN (NEW.amount::text)::numeric(18,2) WHEN NEW.invoice_subtotal_with_tax IS DISTINCT FROM OLD.invoice_subtotal_with_tax THEN (NEW.invoice_subtotal_with_tax::text)::numeric(18,2) ELSE s.rospbu_total_de_la_factura__c END,
        rospbu_subtotal__c = CASE WHEN NEW.invoice_subtotal IS DISTINCT FROM OLD.invoice_subtotal THEN (NEW.invoice_subtotal::text)::numeric(18,2) ELSE s.rospbu_subtotal__c END,
        rospbu_estado__c = CASE WHEN NEW.status IS DISTINCT FROM OLD.status THEN NEW.status::text ELSE s.rospbu_estado__c END,
        rospbu_fecha_de_recibido__c = CASE WHEN NEW.reception_date IS DISTINCT FROM OLD.reception_date THEN (to_char(NEW.reception_date, 'YYYY-MM-DD'))::date ELSE s.rospbu_fecha_de_recibido__c END,
        rospbu_team__c = CASE WHEN NEW.team_id IS DISTINCT FROM OLD.team_id THEN latam.ufn_lf_ref_text('team', NEW.team_id) ELSE s.rospbu_team__c END,
        bmcrf_inv_adicional_info__c = CASE WHEN NEW.additional_info IS DISTINCT FROM OLD.additional_info THEN NEW.additional_info::text ELSE s.bmcrf_inv_adicional_info__c END,
        rospbu_pais__c = CASE WHEN NEW.country_id IS DISTINCT FROM OLD.country_id THEN latam.ufn_lf_ref_text('country', NEW.country_id) ELSE s.rospbu_pais__c END,
        rospbu_bu__c = CASE WHEN NEW.business_unit_id IS DISTINCT FROM OLD.business_unit_id THEN latam.ufn_lf_ref_text('bu', NEW.business_unit_id) ELSE s.rospbu_bu__c END,
        rospbu_erp__c = CASE WHEN NEW.erp_system_id IS DISTINCT FROM OLD.erp_system_id THEN latam.ufn_lf_ref_text('erp', NEW.erp_system_id) ELSE s.rospbu_erp__c END,
        rospbu_withholding__c = CASE WHEN NEW.retencion IS DISTINCT FROM OLD.retencion THEN NEW.retencion::text ELSE s.rospbu_withholding__c END,
        bmcrf_inv_codigo_imputaci_n__c = CASE WHEN NEW.codigo_imputacion IS DISTINCT FROM OLD.codigo_imputacion THEN NEW.codigo_imputacion::text ELSE s.bmcrf_inv_codigo_imputaci_n__c END,
        bmcrf_inv_nro_ar__c = CASE WHEN NEW.nro_ar IS DISTINCT FROM OLD.nro_ar THEN NEW.nro_ar::text ELSE s.bmcrf_inv_nro_ar__c END,
        bmcrf_inv_cantidad__c = CASE WHEN NEW.cantidad IS DISTINCT FROM OLD.cantidad THEN NEW.cantidad::text ELSE s.bmcrf_inv_cantidad__c END,
        bmcrf_inv_producto__c = CASE WHEN NEW.producto IS DISTINCT FROM OLD.producto THEN NEW.producto::text ELSE s.bmcrf_inv_producto__c END,
        bmcrf_inv_np__c = CASE WHEN NEW.np IS DISTINCT FROM OLD.np THEN NEW.np::text ELSE s.bmcrf_inv_np__c END,
        bmcrf_inv_n_de_remito__c = CASE WHEN NEW.nro_remito IS DISTINCT FROM OLD.nro_remito THEN NEW.nro_remito::text ELSE s.bmcrf_inv_n_de_remito__c END,
        bmcrf_inv_filial__c = CASE WHEN NEW.filial IS DISTINCT FROM OLD.filial THEN NEW.filial::text ELSE s.bmcrf_inv_filial__c END,
        bmcrf_inv_n_mero_de_documento__c = CASE WHEN NEW.numero_documento IS DISTINCT FROM OLD.numero_documento THEN NEW.numero_documento::text ELSE s.bmcrf_inv_n_mero_de_documento__c END,
        rospbu_general_comments__c = CASE WHEN NEW.general_comment IS DISTINCT FROM OLD.general_comment THEN NEW.general_comment::text ELSE s.rospbu_general_comments__c END,
        centro_emisor__c = CASE WHEN NEW.centro_emisor IS DISTINCT FROM OLD.centro_emisor THEN NEW.centro_emisor::text ELSE s.centro_emisor__c END,
        fecha_de_vencimiento__c = CASE WHEN NEW.due_date IS DISTINCT FROM OLD.due_date THEN to_char(NEW.due_date, 'YYYY-MM-DD') ELSE s.fecha_de_vencimiento__c END,
        bmcrf_inv_n_de_oc__c = CASE WHEN NEW.po_number IS DISTINCT FROM OLD.po_number THEN NEW.po_number::text ELSE s.bmcrf_inv_n_de_oc__c END,
        instrumento_de_pago__c = CASE WHEN NEW.instrumento_pago IS DISTINCT FROM OLD.instrumento_pago THEN NEW.instrumento_pago::text ELSE s.instrumento_de_pago__c END,
        timbrado__c = CASE WHEN NEW.timbrado IS DISTINCT FROM OLD.timbrado THEN NEW.timbrado::text ELSE s.timbrado__c END,
        bmcrf_inv_bp_number__c = CASE WHEN NEW.bp_number IS DISTINCT FROM OLD.bp_number THEN NEW.bp_number::text ELSE s.bmcrf_inv_bp_number__c END,
        bmcrf_inv_n_mero_de_liquidaci_n__c = CASE WHEN NEW.numero_liquidacion IS DISTINCT FROM OLD.numero_liquidacion THEN NEW.numero_liquidacion::text ELSE s.bmcrf_inv_n_mero_de_liquidaci_n__c END,
        bmcrf_inv_branch_plant__c = CASE WHEN NEW.branch_plant IS DISTINCT FROM OLD.branch_plant THEN NEW.branch_plant::text ELSE s.bmcrf_inv_branch_plant__c END,
        createddate = CASE WHEN NEW.created_at IS DISTINCT FROM OLD.created_at THEN (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.createddate END,
        lastmodifieddate = CASE WHEN NEW.updated_at IS DISTINCT FROM OLD.updated_at THEN (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.lastmodifieddate END,
        rospbu_urgente__c = CASE WHEN NEW.urgent IS DISTINCT FROM OLD.urgent THEN (CASE WHEN NEW.urgent THEN 'true' WHEN NOT NEW.urgent THEN 'false' END)::boolean ELSE s.rospbu_urgente__c END,
        rospbu_isexception__c = CASE WHEN NEW.is_exception IS DISTINCT FROM OLD.is_exception THEN (CASE WHEN NEW.is_exception THEN 'true' WHEN NOT NEW.is_exception THEN 'false' END)::boolean ELSE s.rospbu_isexception__c END,
        rospbu_is_pending_exception__c = CASE WHEN NEW.is_pending_exception IS DISTINCT FROM OLD.is_pending_exception THEN (CASE WHEN NEW.is_pending_exception THEN 'true' WHEN NOT NEW.is_pending_exception THEN 'false' END)::boolean ELSE s.rospbu_is_pending_exception__c END,
        rospbu_contiene_iva__c = CASE WHEN NEW.contains_vat IS DISTINCT FROM OLD.contains_vat THEN CASE WHEN NEW.contains_vat THEN 'true' WHEN NOT NEW.contains_vat THEN 'false' END ELSE s.rospbu_contiene_iva__c END,
        rospbu_anticipo__c = CASE WHEN NEW.advance_payment IS DISTINCT FROM OLD.advance_payment THEN CASE WHEN NEW.advance_payment THEN 'true' WHEN NOT NEW.advance_payment THEN 'false' END ELSE s.rospbu_anticipo__c END,
        rospbu_usuario_bu__c = CASE WHEN NEW.bu_user_id IS DISTINCT FROM OLD.bu_user_id THEN latam.ufn_lf_user_ref(NEW.bu_user_id) ELSE s.rospbu_usuario_bu__c END,
        rospbu_user__c = CASE WHEN NEW.user_id IS DISTINCT FROM OLD.user_id THEN latam.ufn_lf_user_ref(NEW.user_id) ELSE s.rospbu_user__c END,
        rospbu_approver__c = CASE WHEN NEW.approver_id IS DISTINCT FROM OLD.approver_id THEN latam.ufn_lf_user_ref(NEW.approver_id) ELSE s.rospbu_approver__c END,
        rospbu_a_b_number__c = CASE WHEN NEW.ab_number IS DISTINCT FROM OLD.ab_number THEN NEW.ab_number::text ELSE s.rospbu_a_b_number__c END,
        rospbu_cuit_ab_number__c = CASE WHEN NEW.cuit_ab_number IS DISTINCT FROM OLD.cuit_ab_number THEN NEW.cuit_ab_number::text ELSE s.rospbu_cuit_ab_number__c END,
        rospbu_client_email__c = CASE WHEN NEW.client_email IS DISTINCT FROM OLD.client_email THEN NEW.client_email::text ELSE s.rospbu_client_email__c END,
        rospbu_email_subject__c = CASE WHEN NEW.email_subject IS DISTINCT FROM OLD.email_subject THEN NEW.email_subject::text ELSE s.rospbu_email_subject__c END,
        rospbu_empresa_receptora__c = CASE WHEN NEW.receiving_company IS DISTINCT FROM OLD.receiving_company THEN NEW.receiving_company::text ELSE s.rospbu_empresa_receptora__c END,
        rospbu_id_solicitud_de_servicio__c = CASE WHEN NEW.service_request_id IS DISTINCT FROM OLD.service_request_id THEN NEW.service_request_id::text ELSE s.rospbu_id_solicitud_de_servicio__c END,
        bmcrf_cuenta_contable__c = CASE WHEN NEW.accounting_account IS DISTINCT FROM OLD.accounting_account THEN NEW.accounting_account::text ELSE s.bmcrf_cuenta_contable__c END,
        rospbu_cod_autorizacion__c = CASE WHEN NEW.authorization_code IS DISTINCT FROM OLD.authorization_code THEN NEW.authorization_code::text ELSE s.rospbu_cod_autorizacion__c END,
        rospbu_cod_control__c = CASE WHEN NEW.control_code IS DISTINCT FROM OLD.control_code THEN NEW.control_code::text ELSE s.rospbu_cod_control__c END,
        rospbu_number_anticipo__c = CASE WHEN NEW.advance_number IS DISTINCT FROM OLD.advance_number THEN NEW.advance_number::text ELSE s.rospbu_number_anticipo__c END,
        rospbu_importe_valor_exento__c = CASE WHEN NEW.exempt_amount IS DISTINCT FROM OLD.exempt_amount THEN NEW.exempt_amount::text ELSE s.rospbu_importe_valor_exento__c END,
        rospbu_importe_valor_descuento__c = CASE WHEN NEW.discount_amount IS DISTINCT FROM OLD.discount_amount THEN NEW.discount_amount::text ELSE s.rospbu_importe_valor_descuento__c END,
        rospbu_exception_comment__c = CASE WHEN NEW.exception_comment IS DISTINCT FROM OLD.exception_comment THEN NEW.exception_comment::text ELSE s.rospbu_exception_comment__c END,
        rospbu_pending_exception_comment__c = CASE WHEN NEW.pending_exception_comment IS DISTINCT FROM OLD.pending_exception_comment THEN NEW.pending_exception_comment::text ELSE s.rospbu_pending_exception_comment__c END,
        rospbu_approver_comments__c = CASE WHEN NEW.approver_comments IS DISTINCT FROM OLD.approver_comments THEN NEW.approver_comments::text ELSE s.rospbu_approver_comments__c END,
        rospbu_reject_reason__c = CASE WHEN NEW.reject_reason IS DISTINCT FROM OLD.reject_reason THEN NEW.reject_reason::text ELSE s.rospbu_reject_reason__c END,
        rospbu_tipo_de_registro__c = CASE WHEN NEW.record_type IS DISTINCT FROM OLD.record_type THEN NEW.record_type::text ELSE s.rospbu_tipo_de_registro__c END,
        rospbu_categoria_excepcion__c = CASE WHEN NEW.exception_category IS DISTINCT FROM OLD.exception_category THEN NEW.exception_category::text ELSE s.rospbu_categoria_excepcion__c END,
        rospbu_categoria_rechazo__c = CASE WHEN NEW.rejection_category IS DISTINCT FROM OLD.rejection_category THEN NEW.rejection_category::text ELSE s.rospbu_categoria_rechazo__c END,
        rospbu_tipo_de_documento__c = CASE WHEN NEW.document_type IS DISTINCT FROM OLD.document_type THEN NEW.document_type::text ELSE s.rospbu_tipo_de_documento__c END,
        rospbu_subproceso__c = CASE WHEN NEW.sub_process IS DISTINCT FROM OLD.sub_process THEN NEW.sub_process::text ELSE s.rospbu_subproceso__c END,
        rospbu_n_de_of__c = CASE WHEN NEW.of_number IS DISTINCT FROM OLD.of_number THEN (NEW.of_number::text)::numeric(18,0) ELSE s.rospbu_n_de_of__c END,
        rospbu_of_approver1__c = CASE WHEN NEW.of_approver_1_id IS DISTINCT FROM OLD.of_approver_1_id THEN latam.ufn_lf_user_ref(NEW.of_approver_1_id) ELSE s.rospbu_of_approver1__c END,
        rospbu_of_approver2__c = CASE WHEN NEW.of_approver_2_id IS DISTINCT FROM OLD.of_approver_2_id THEN latam.ufn_lf_user_ref(NEW.of_approver_2_id) ELSE s.rospbu_of_approver2__c END,
        rospbu_of_approver3__c = CASE WHEN NEW.of_approver_3_id IS DISTINCT FROM OLD.of_approver_3_id THEN latam.ufn_lf_user_ref(NEW.of_approver_3_id) ELSE s.rospbu_of_approver3__c END,
        rospbu_of_approver4__c = CASE WHEN NEW.of_approver_4_id IS DISTINCT FROM OLD.of_approver_4_id THEN latam.ufn_lf_user_ref(NEW.of_approver_4_id) ELSE s.rospbu_of_approver4__c END,
        rospbu_of_approver5__c = CASE WHEN NEW.of_approver_5_id IS DISTINCT FROM OLD.of_approver_5_id THEN latam.ufn_lf_user_ref(NEW.of_approver_5_id) ELSE s.rospbu_of_approver5__c END,
        rospbu_of_approver6__c = CASE WHEN NEW.of_approver_6_id IS DISTINCT FROM OLD.of_approver_6_id THEN latam.ufn_lf_user_ref(NEW.of_approver_6_id) ELSE s.rospbu_of_approver6__c END,
        rospbu_of_approver7__c = CASE WHEN NEW.of_approver_7_id IS DISTINCT FROM OLD.of_approver_7_id THEN latam.ufn_lf_user_ref(NEW.of_approver_7_id) ELSE s.rospbu_of_approver7__c END,
        rospbu_of_approver8__c = CASE WHEN NEW.of_approver_8_id IS DISTINCT FROM OLD.of_approver_8_id THEN latam.ufn_lf_user_ref(NEW.of_approver_8_id) ELSE s.rospbu_of_approver8__c END,
        rospbu_of_approver9__c = CASE WHEN NEW.of_approver_9_id IS DISTINCT FROM OLD.of_approver_9_id THEN latam.ufn_lf_user_ref(NEW.of_approver_9_id) ELSE s.rospbu_of_approver9__c END,
        rospbu_of_approver10__c = CASE WHEN NEW.of_approver_10_id IS DISTINCT FROM OLD.of_approver_10_id THEN latam.ufn_lf_user_ref(NEW.of_approver_10_id) ELSE s.rospbu_of_approver10__c END,
        rospbu_benef_alternativo__c = CASE WHEN NEW.benef_alternativo IS DISTINCT FROM OLD.benef_alternativo THEN NEW.benef_alternativo::text ELSE s.rospbu_benef_alternativo__c END,
        rospbu_benef_alternativo_name__c = CASE WHEN NEW.benef_alternativo_name IS DISTINCT FROM OLD.benef_alternativo_name THEN NEW.benef_alternativo_name::text ELSE s.rospbu_benef_alternativo_name__c END,
        rospbu_plazo_de_pago_cuit__c = CASE WHEN NEW.payment_term IS DISTINCT FROM OLD.payment_term THEN (NEW.payment_term::text)::numeric(18,0) ELSE s.rospbu_plazo_de_pago_cuit__c END
    WHERE s.id = OLD.sf_id;
    UPDATE latam.rospbu_invoice_app a SET
        module_id = CASE WHEN NEW.module_id IS DISTINCT FROM OLD.module_id THEN NEW.module_id ELSE a.module_id END,
        process_id = CASE WHEN NEW.process_id IS DISTINCT FROM OLD.process_id THEN NEW.process_id ELSE a.process_id END,
        origin_city_id = CASE WHEN NEW.origin_city_id IS DISTINCT FROM OLD.origin_city_id THEN NEW.origin_city_id ELSE a.origin_city_id END,
        destination_city_id = CASE WHEN NEW.destination_city_id IS DISTINCT FROM OLD.destination_city_id THEN NEW.destination_city_id ELSE a.destination_city_id END,
        team_id = CASE WHEN NEW.team_id IS DISTINCT FROM OLD.team_id THEN NEW.team_id ELSE a.team_id END,
        assigned_user_id = CASE WHEN NEW.assigned_user_id IS DISTINCT FROM OLD.assigned_user_id THEN NEW.assigned_user_id ELSE a.assigned_user_id END,
        claim_number = CASE WHEN NEW.claim_number IS DISTINCT FROM OLD.claim_number THEN NEW.claim_number ELSE a.claim_number END,
        created_by = CASE WHEN NEW.created_by IS DISTINCT FROM OLD.created_by THEN NEW.created_by ELSE a.created_by END,
        updated_by = CASE WHEN NEW.updated_by IS DISTINCT FROM OLD.updated_by THEN NEW.updated_by ELSE a.updated_by END,
        row_version = CASE WHEN NEW.row_version IS DISTINCT FROM OLD.row_version THEN NEW.row_version ELSE a.row_version END,
        coding_user_id = CASE WHEN NEW.coding_user_id IS DISTINCT FROM OLD.coding_user_id THEN NEW.coding_user_id ELSE a.coding_user_id END,
        flow_turn_down = CASE WHEN NEW.flow_turn_down IS DISTINCT FROM OLD.flow_turn_down THEN NEW.flow_turn_down ELSE a.flow_turn_down END,
        updated_at = now()
    WHERE a.sf_id = OLD.sf_id;
    v_old := to_jsonb(OLD);
    SELECT * INTO NEW FROM latam.vw_rospbu_invoices WHERE sf_id = OLD.sf_id;
    PERFORM latam.ufn_invoice_audit_record('rospbu', 'UPDATE', v_old, to_jsonb(NEW));
    RETURN NEW;
END;
$$;
