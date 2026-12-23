-- =====================================================================
-- latam.ufn_vw_gpp_invoices_write - INSTEAD OF INSERT / UPDATE / DELETE trigger of latam.vw_gpp_invoices:
-- writes the Salesforce sheet columns (cast to their types; CA400 field errors for over-long values) and the companion columns,
-- then the invoice audit log (as the old audit trigger did).
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_vw_gpp_invoices_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_sf  text;
    v_old jsonb;
    v_err jsonb := '{}';
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM latam.gp_invoice WHERE id = OLD.sf_id;
        PERFORM latam.ufn_invoice_audit_record('gpp', 'DELETE', to_jsonb(OLD), NULL);
        RETURN OLD;
    END IF;

    IF TG_OP = 'INSERT' THEN
        IF length(latam.ufn_lf_ref_text('station', NEW.station_id)) > 255 THEN v_err := v_err || jsonb_build_object('station_id', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.first_invoice_number::text) > 5 THEN v_err := v_err || jsonb_build_object('first_invoice_number', 'Too long (max 5 characters)'); END IF;
        IF length(NEW.second_invoice_number::text) > 8 THEN v_err := v_err || jsonb_build_object('second_invoice_number', 'Too long (max 8 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('process', NEW.process_id)) > 255 THEN v_err := v_err || jsonb_build_object('process_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('city', NEW.origin_city_id)) > 255 THEN v_err := v_err || jsonb_build_object('origin_city_id', 'Too long (max 255 characters)'); END IF;
        IF length(latam.ufn_lf_ref_text('city', NEW.destination_city_id)) > 255 THEN v_err := v_err || jsonb_build_object('destination_city_id', 'Too long (max 255 characters)'); END IF;
        IF length(NEW.gp_code_of_imputation::text) > 18 THEN v_err := v_err || jsonb_build_object('gp_code_of_imputation', 'Too long (max 18 characters)'); END IF;
        IF length(NEW.owner_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('owner_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF length(NEW.user_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('user_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF length(NEW.ros_cuit_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('ros_cuit_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF length(NEW.computation_formula::text) > 1300 THEN v_err := v_err || jsonb_build_object('computation_formula', 'Too long (max 1300 characters)'); END IF;
        IF length(NEW.client_email::text) > 80 THEN v_err := v_err || jsonb_build_object('client_email', 'Too long (max 80 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
        v_sf := coalesce(NEW.sf_id, latam.ufn_lf_new_sf_id());
        INSERT INTO latam.gp_invoice (id, name, bmcrf_cuit__c, bmcrf_cuit_formula__c, bmcrf_vendor_name__c, bmcrf_country_station__c, bmcrf_1_invoice_number__c, bmcrf_2_invoice_number__c, bmcrf_invoice_date__c, bmcrf_credit_note__c, bmcrf_invoice_currency__c, bmcrf_invoice_total__c, bmcrf_status__c, bmcrf_reception_date_time__c, bmcrf_email_reception_date__c, bmcrf_change_process__c, bmcrf_origin__c, bmcrf_destination__c, bmcrf_claim_number__c, bmcrf_additional_info__c, id_filenet__c, bmc_1_and_2_invoice_number_cancel__c, bmcrf_1_invoice_number_cancel__c, bmcrf_2_invoice_number_cancel__c, bmcrf_ab_number__c, bmcrf_accounting_register__c, bmcrf_code_of_imputation__c, bmcrf_code_of_imputation_str__c, bmcrf_computation__c, bmcrf_cost_center__c, bmcrf_jde_number__c, bmcrf_nro_de_o6__c, bmcrf_po_number__c, bmcrf_ce_number__c, ownerid, bmcrf_user__c, bmcrf_aprobacion_ajuste__c, bmcrf_branch_plant__c, bmcrf_center__c, bmcrf_code_type__c, bmcrf_drei__c, bmcrf_doc_ajuste__c, bmcrf_inst_payment__c, bmcrf_invoice_type__c, bmcrf_order_tyoe__c, bmcrf_pending_reason__c, bmcrf_reject_reason__c, bmcrf_subprocess__c, bmcrf_producto__c, bmcrf_code_area__c, bmcrf_cbs_observation__c, bmcrf_computation_formula__c, bmcrf_code_expense_type__c, bmcrf_code_description__c, bmcrf_admin_observation__c, bmcrf_approval_observation__c, bmcrf_attachmentname_before_change__c, bmcrf_credit_note_comments__c, bmcrf_distribution_type__c, bmcrf_notes__c, bmcrf_observation__c, bmcrf_reject_observation__c, bmcrf_clientemail__c, bmcrf_admin_approved_date__c, bmcrf_approval_date__c, bmcrf_cae_expiration_date__c, bmcrf_processed_date__c, bmcrf_rejection_date__c, bmcrf_due_date_invoice__c, bmcrf_cae_number__c, bmcrf_exchange_rate__c, bmcrf_payment_terms__c, bmcrf_cantidad__c, bmcrf_boortmal_invoice__c, bu_employee_approver_done__c, bmcrf_distribution__c, bmcrf_downloaded_invoice__c, bmcrf_have_po__c, bmcrf_high_priority__c, bmcrf_invoice_paid__c, bmcrf_need_approval__c, bmcrf_po_attached__c, bmcrf_gp_vipcontroldone__c, createddate, lastmodifieddate)
        VALUES (v_sf, NEW.invoice_code::text,
                coalesce(latam.ufn_lf_vendor_sf_id('gpp', NEW.vendor_id), NEW.ros_cuit_legacy_id::text),
                (SELECT c.cuit FROM latam.vw_gpp_vendors c WHERE c.id = NEW.vendor_id),
                (SELECT c.legal_name FROM latam.vw_gpp_vendors c WHERE c.id = NEW.vendor_id),
                latam.ufn_lf_ref_text('station', NEW.station_id),
                NEW.first_invoice_number::text,
                NEW.second_invoice_number::text,
                (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date,
                (CASE WHEN NEW.credit_note THEN 'true' WHEN NOT NEW.credit_note THEN 'false' END)::boolean,
                NEW.currency_code::text,
                (NEW.amount::text)::numeric(18,2),
                NEW.status::text,
                (to_char(NEW.reception_date, 'YYYY-MM-DD'))::timestamptz(0),
                (to_char(NEW.email_reception_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                latam.ufn_lf_ref_text('process', NEW.process_id),
                latam.ufn_lf_ref_text('city', NEW.origin_city_id),
                latam.ufn_lf_ref_text('city', NEW.destination_city_id),
                (NEW.claim_number::text)::numeric(18,2),
                NEW.additional_info::text,
                NEW.filenet_id::text,
                NEW.invoice_1a_2a_cancel::text,
                NEW.first_invoice_number_cancel::text,
                NEW.second_invoice_number_cancel::text,
                NEW.ab_number::text,
                (NEW.accounting_register::text)::numeric(18,0),
                NEW.code_of_imputation::text,
                NEW.code_of_imputation_str::text,
                NEW.gp_code_of_imputation::text,
                (NEW.cost_center::text)::numeric(18,0),
                NEW.jde_number::text,
                NEW.nro_de_o6::text,
                NEW.po_number::text,
                NEW.x1_number::text,
                NEW.owner_legacy_id::text,
                NEW.user_legacy_id::text,
                NEW.adjustment_approval::text,
                NEW.branch_plant::text,
                NEW.center::text,
                NEW.code_type::text,
                NEW.drei::text,
                NEW.adjustment_doc::text,
                NEW.installment_payment::text,
                NEW.invoice_type::text,
                NEW.order_type::text,
                NEW.pending_reason::text,
                NEW.reject_reason::text,
                NEW.sub_process::text,
                NEW.producto::text,
                NEW.area::text,
                NEW.cbs_observation::text,
                NEW.computation_formula::text,
                NEW.expense_type::text,
                NEW.description::text,
                NEW.admin_observation::text,
                NEW.approval_observation::text,
                NEW.attachment_name_before_change::text,
                NEW.credit_note_comments::text,
                NEW.distribution_type::text,
                NEW.notes::text,
                NEW.observation::text,
                NEW.reject_observation::text,
                NEW.client_email::text,
                (to_char(NEW.admin_approved_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.approval_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.cae_expiration_date, 'YYYY-MM-DD'))::date,
                (to_char(NEW.processed_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.rejection_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.due_date_invoice, 'YYYY-MM-DD'))::date,
                (NEW.cae_number::text)::numeric(15,0),
                (NEW.exchange_rate::text)::numeric(18,2),
                (NEW.payment_term::text)::numeric(18,0),
                (NEW.cantidad::text)::numeric(18,0),
                (CASE WHEN NEW.is_boortmal_invoice THEN 'true' WHEN NOT NEW.is_boortmal_invoice THEN 'false' END)::boolean,
                (CASE WHEN NEW.bu_employee_approver_done THEN 'true' WHEN NOT NEW.bu_employee_approver_done THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_distribution THEN 'true' WHEN NOT NEW.is_distribution THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_downloaded_invoice THEN 'true' WHEN NOT NEW.is_downloaded_invoice THEN 'false' END)::boolean,
                (CASE WHEN NEW.has_po THEN 'true' WHEN NOT NEW.has_po THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_high_priority THEN 'true' WHEN NOT NEW.is_high_priority THEN 'false' END)::boolean,
                (CASE WHEN NEW.is_invoice_paid THEN 'true' WHEN NOT NEW.is_invoice_paid THEN 'false' END)::boolean,
                (CASE WHEN NEW.need_approval THEN 'true' WHEN NOT NEW.need_approval THEN 'false' END)::boolean,
                (CASE WHEN NEW.po_attached THEN 'true' WHEN NOT NEW.po_attached THEN 'false' END)::boolean,
                (CASE WHEN NEW.vip_control_done THEN 'true' WHEN NOT NEW.vip_control_done THEN 'false' END)::boolean,
                (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
                (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0));
        -- the companion row was made by the sheet table's fill trigger; now set the app values given by the caller
        UPDATE latam.gp_invoice_app a SET
        id = coalesce(NEW.id, a.id),
        module_id = coalesce(NEW.module_id, a.module_id),
        team_id = coalesce(NEW.team_id, a.team_id),
        assigned_user_id = NEW.assigned_user_id,
        created_by = NEW.created_by,
        updated_by = NEW.updated_by,
        row_version = coalesce(NEW.row_version, 1),
        stage = NEW.stage
        WHERE a.sf_id = v_sf;
        SELECT * INTO NEW FROM latam.vw_gpp_invoices WHERE sf_id = v_sf;
        PERFORM latam.ufn_invoice_audit_record('gpp', 'INSERT', NULL, to_jsonb(NEW));
        RETURN NEW;
    END IF;

    -- UPDATE
        IF NEW.station_id IS DISTINCT FROM OLD.station_id AND length(latam.ufn_lf_ref_text('station', NEW.station_id)) > 255 THEN v_err := v_err || jsonb_build_object('station_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.first_invoice_number IS DISTINCT FROM OLD.first_invoice_number AND length(NEW.first_invoice_number::text) > 5 THEN v_err := v_err || jsonb_build_object('first_invoice_number', 'Too long (max 5 characters)'); END IF;
        IF NEW.second_invoice_number IS DISTINCT FROM OLD.second_invoice_number AND length(NEW.second_invoice_number::text) > 8 THEN v_err := v_err || jsonb_build_object('second_invoice_number', 'Too long (max 8 characters)'); END IF;
        IF NEW.process_id IS DISTINCT FROM OLD.process_id AND length(latam.ufn_lf_ref_text('process', NEW.process_id)) > 255 THEN v_err := v_err || jsonb_build_object('process_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.origin_city_id IS DISTINCT FROM OLD.origin_city_id AND length(latam.ufn_lf_ref_text('city', NEW.origin_city_id)) > 255 THEN v_err := v_err || jsonb_build_object('origin_city_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.destination_city_id IS DISTINCT FROM OLD.destination_city_id AND length(latam.ufn_lf_ref_text('city', NEW.destination_city_id)) > 255 THEN v_err := v_err || jsonb_build_object('destination_city_id', 'Too long (max 255 characters)'); END IF;
        IF NEW.gp_code_of_imputation IS DISTINCT FROM OLD.gp_code_of_imputation AND length(NEW.gp_code_of_imputation::text) > 18 THEN v_err := v_err || jsonb_build_object('gp_code_of_imputation', 'Too long (max 18 characters)'); END IF;
        IF NEW.owner_legacy_id IS DISTINCT FROM OLD.owner_legacy_id AND length(NEW.owner_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('owner_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF NEW.user_legacy_id IS DISTINCT FROM OLD.user_legacy_id AND length(NEW.user_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('user_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF NEW.ros_cuit_legacy_id IS DISTINCT FROM OLD.ros_cuit_legacy_id AND length(NEW.ros_cuit_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('ros_cuit_legacy_id', 'Too long (max 18 characters)'); END IF;
        IF NEW.computation_formula IS DISTINCT FROM OLD.computation_formula AND length(NEW.computation_formula::text) > 1300 THEN v_err := v_err || jsonb_build_object('computation_formula', 'Too long (max 1300 characters)'); END IF;
        IF NEW.client_email IS DISTINCT FROM OLD.client_email AND length(NEW.client_email::text) > 80 THEN v_err := v_err || jsonb_build_object('client_email', 'Too long (max 80 characters)'); END IF;
        PERFORM latam.ufn_lf_field_errors(v_err);
    PERFORM latam.ufn_gpp_invoice_companion_add(ARRAY[OLD.sf_id]);
    UPDATE latam.gp_invoice s SET
        name = CASE WHEN NEW.invoice_code IS DISTINCT FROM OLD.invoice_code THEN NEW.invoice_code::text ELSE s.name END,
        bmcrf_cuit__c = CASE WHEN NEW.vendor_id IS DISTINCT FROM OLD.vendor_id THEN latam.ufn_lf_vendor_sf_id('gpp', NEW.vendor_id) WHEN NEW.ros_cuit_legacy_id IS DISTINCT FROM OLD.ros_cuit_legacy_id THEN NEW.ros_cuit_legacy_id::text ELSE s.bmcrf_cuit__c END,
        bmcrf_cuit_formula__c = CASE WHEN NEW.vendor_id IS DISTINCT FROM OLD.vendor_id THEN (SELECT c.cuit FROM latam.vw_gpp_vendors c WHERE c.id = NEW.vendor_id) ELSE s.bmcrf_cuit_formula__c END,
        bmcrf_vendor_name__c = CASE WHEN NEW.vendor_id IS DISTINCT FROM OLD.vendor_id THEN (SELECT c.legal_name FROM latam.vw_gpp_vendors c WHERE c.id = NEW.vendor_id) ELSE s.bmcrf_vendor_name__c END,
        bmcrf_country_station__c = CASE WHEN NEW.station_id IS DISTINCT FROM OLD.station_id THEN latam.ufn_lf_ref_text('station', NEW.station_id) ELSE s.bmcrf_country_station__c END,
        bmcrf_1_invoice_number__c = CASE WHEN NEW.first_invoice_number IS DISTINCT FROM OLD.first_invoice_number THEN NEW.first_invoice_number::text ELSE s.bmcrf_1_invoice_number__c END,
        bmcrf_2_invoice_number__c = CASE WHEN NEW.second_invoice_number IS DISTINCT FROM OLD.second_invoice_number THEN NEW.second_invoice_number::text ELSE s.bmcrf_2_invoice_number__c END,
        bmcrf_invoice_date__c = CASE WHEN NEW.invoice_date IS DISTINCT FROM OLD.invoice_date THEN (to_char(NEW.invoice_date, 'YYYY-MM-DD'))::date ELSE s.bmcrf_invoice_date__c END,
        bmcrf_credit_note__c = CASE WHEN NEW.credit_note IS DISTINCT FROM OLD.credit_note THEN (CASE WHEN NEW.credit_note THEN 'true' WHEN NOT NEW.credit_note THEN 'false' END)::boolean ELSE s.bmcrf_credit_note__c END,
        bmcrf_invoice_currency__c = CASE WHEN NEW.currency_code IS DISTINCT FROM OLD.currency_code THEN NEW.currency_code::text ELSE s.bmcrf_invoice_currency__c END,
        bmcrf_invoice_total__c = CASE WHEN NEW.amount IS DISTINCT FROM OLD.amount THEN (NEW.amount::text)::numeric(18,2) ELSE s.bmcrf_invoice_total__c END,
        bmcrf_status__c = CASE WHEN NEW.status IS DISTINCT FROM OLD.status THEN NEW.status::text ELSE s.bmcrf_status__c END,
        bmcrf_reception_date_time__c = CASE WHEN NEW.reception_date IS DISTINCT FROM OLD.reception_date THEN (to_char(NEW.reception_date, 'YYYY-MM-DD'))::timestamptz(0) ELSE s.bmcrf_reception_date_time__c END,
        bmcrf_email_reception_date__c = CASE WHEN NEW.email_reception_date IS DISTINCT FROM OLD.email_reception_date THEN (to_char(NEW.email_reception_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.bmcrf_email_reception_date__c END,
        bmcrf_change_process__c = CASE WHEN NEW.process_id IS DISTINCT FROM OLD.process_id THEN latam.ufn_lf_ref_text('process', NEW.process_id) ELSE s.bmcrf_change_process__c END,
        bmcrf_origin__c = CASE WHEN NEW.origin_city_id IS DISTINCT FROM OLD.origin_city_id THEN latam.ufn_lf_ref_text('city', NEW.origin_city_id) ELSE s.bmcrf_origin__c END,
        bmcrf_destination__c = CASE WHEN NEW.destination_city_id IS DISTINCT FROM OLD.destination_city_id THEN latam.ufn_lf_ref_text('city', NEW.destination_city_id) ELSE s.bmcrf_destination__c END,
        bmcrf_claim_number__c = CASE WHEN NEW.claim_number IS DISTINCT FROM OLD.claim_number THEN (NEW.claim_number::text)::numeric(18,2) ELSE s.bmcrf_claim_number__c END,
        bmcrf_additional_info__c = CASE WHEN NEW.additional_info IS DISTINCT FROM OLD.additional_info THEN NEW.additional_info::text ELSE s.bmcrf_additional_info__c END,
        id_filenet__c = CASE WHEN NEW.filenet_id IS DISTINCT FROM OLD.filenet_id THEN NEW.filenet_id::text ELSE s.id_filenet__c END,
        bmc_1_and_2_invoice_number_cancel__c = CASE WHEN NEW.invoice_1a_2a_cancel IS DISTINCT FROM OLD.invoice_1a_2a_cancel THEN NEW.invoice_1a_2a_cancel::text ELSE s.bmc_1_and_2_invoice_number_cancel__c END,
        bmcrf_1_invoice_number_cancel__c = CASE WHEN NEW.first_invoice_number_cancel IS DISTINCT FROM OLD.first_invoice_number_cancel THEN NEW.first_invoice_number_cancel::text ELSE s.bmcrf_1_invoice_number_cancel__c END,
        bmcrf_2_invoice_number_cancel__c = CASE WHEN NEW.second_invoice_number_cancel IS DISTINCT FROM OLD.second_invoice_number_cancel THEN NEW.second_invoice_number_cancel::text ELSE s.bmcrf_2_invoice_number_cancel__c END,
        bmcrf_ab_number__c = CASE WHEN NEW.ab_number IS DISTINCT FROM OLD.ab_number THEN NEW.ab_number::text ELSE s.bmcrf_ab_number__c END,
        bmcrf_accounting_register__c = CASE WHEN NEW.accounting_register IS DISTINCT FROM OLD.accounting_register THEN (NEW.accounting_register::text)::numeric(18,0) ELSE s.bmcrf_accounting_register__c END,
        bmcrf_code_of_imputation__c = CASE WHEN NEW.code_of_imputation IS DISTINCT FROM OLD.code_of_imputation THEN NEW.code_of_imputation::text ELSE s.bmcrf_code_of_imputation__c END,
        bmcrf_code_of_imputation_str__c = CASE WHEN NEW.code_of_imputation_str IS DISTINCT FROM OLD.code_of_imputation_str THEN NEW.code_of_imputation_str::text ELSE s.bmcrf_code_of_imputation_str__c END,
        bmcrf_computation__c = CASE WHEN NEW.gp_code_of_imputation IS DISTINCT FROM OLD.gp_code_of_imputation THEN NEW.gp_code_of_imputation::text ELSE s.bmcrf_computation__c END,
        bmcrf_cost_center__c = CASE WHEN NEW.cost_center IS DISTINCT FROM OLD.cost_center THEN (NEW.cost_center::text)::numeric(18,0) ELSE s.bmcrf_cost_center__c END,
        bmcrf_jde_number__c = CASE WHEN NEW.jde_number IS DISTINCT FROM OLD.jde_number THEN NEW.jde_number::text ELSE s.bmcrf_jde_number__c END,
        bmcrf_nro_de_o6__c = CASE WHEN NEW.nro_de_o6 IS DISTINCT FROM OLD.nro_de_o6 THEN NEW.nro_de_o6::text ELSE s.bmcrf_nro_de_o6__c END,
        bmcrf_po_number__c = CASE WHEN NEW.po_number IS DISTINCT FROM OLD.po_number THEN NEW.po_number::text ELSE s.bmcrf_po_number__c END,
        bmcrf_ce_number__c = CASE WHEN NEW.x1_number IS DISTINCT FROM OLD.x1_number THEN NEW.x1_number::text ELSE s.bmcrf_ce_number__c END,
        ownerid = CASE WHEN NEW.owner_legacy_id IS DISTINCT FROM OLD.owner_legacy_id THEN NEW.owner_legacy_id::text ELSE s.ownerid END,
        bmcrf_user__c = CASE WHEN NEW.user_legacy_id IS DISTINCT FROM OLD.user_legacy_id THEN NEW.user_legacy_id::text ELSE s.bmcrf_user__c END,
        bmcrf_aprobacion_ajuste__c = CASE WHEN NEW.adjustment_approval IS DISTINCT FROM OLD.adjustment_approval THEN NEW.adjustment_approval::text ELSE s.bmcrf_aprobacion_ajuste__c END,
        bmcrf_branch_plant__c = CASE WHEN NEW.branch_plant IS DISTINCT FROM OLD.branch_plant THEN NEW.branch_plant::text ELSE s.bmcrf_branch_plant__c END,
        bmcrf_center__c = CASE WHEN NEW.center IS DISTINCT FROM OLD.center THEN NEW.center::text ELSE s.bmcrf_center__c END,
        bmcrf_code_type__c = CASE WHEN NEW.code_type IS DISTINCT FROM OLD.code_type THEN NEW.code_type::text ELSE s.bmcrf_code_type__c END,
        bmcrf_drei__c = CASE WHEN NEW.drei IS DISTINCT FROM OLD.drei THEN NEW.drei::text ELSE s.bmcrf_drei__c END,
        bmcrf_doc_ajuste__c = CASE WHEN NEW.adjustment_doc IS DISTINCT FROM OLD.adjustment_doc THEN NEW.adjustment_doc::text ELSE s.bmcrf_doc_ajuste__c END,
        bmcrf_inst_payment__c = CASE WHEN NEW.installment_payment IS DISTINCT FROM OLD.installment_payment THEN NEW.installment_payment::text ELSE s.bmcrf_inst_payment__c END,
        bmcrf_invoice_type__c = CASE WHEN NEW.invoice_type IS DISTINCT FROM OLD.invoice_type THEN NEW.invoice_type::text ELSE s.bmcrf_invoice_type__c END,
        bmcrf_order_tyoe__c = CASE WHEN NEW.order_type IS DISTINCT FROM OLD.order_type THEN NEW.order_type::text ELSE s.bmcrf_order_tyoe__c END,
        bmcrf_pending_reason__c = CASE WHEN NEW.pending_reason IS DISTINCT FROM OLD.pending_reason THEN NEW.pending_reason::text ELSE s.bmcrf_pending_reason__c END,
        bmcrf_reject_reason__c = CASE WHEN NEW.reject_reason IS DISTINCT FROM OLD.reject_reason THEN NEW.reject_reason::text ELSE s.bmcrf_reject_reason__c END,
        bmcrf_subprocess__c = CASE WHEN NEW.sub_process IS DISTINCT FROM OLD.sub_process THEN NEW.sub_process::text ELSE s.bmcrf_subprocess__c END,
        bmcrf_producto__c = CASE WHEN NEW.producto IS DISTINCT FROM OLD.producto THEN NEW.producto::text ELSE s.bmcrf_producto__c END,
        bmcrf_code_area__c = CASE WHEN NEW.area IS DISTINCT FROM OLD.area THEN NEW.area::text ELSE s.bmcrf_code_area__c END,
        bmcrf_cbs_observation__c = CASE WHEN NEW.cbs_observation IS DISTINCT FROM OLD.cbs_observation THEN NEW.cbs_observation::text ELSE s.bmcrf_cbs_observation__c END,
        bmcrf_computation_formula__c = CASE WHEN NEW.computation_formula IS DISTINCT FROM OLD.computation_formula THEN NEW.computation_formula::text ELSE s.bmcrf_computation_formula__c END,
        bmcrf_code_expense_type__c = CASE WHEN NEW.expense_type IS DISTINCT FROM OLD.expense_type THEN NEW.expense_type::text ELSE s.bmcrf_code_expense_type__c END,
        bmcrf_code_description__c = CASE WHEN NEW.description IS DISTINCT FROM OLD.description THEN NEW.description::text ELSE s.bmcrf_code_description__c END,
        bmcrf_admin_observation__c = CASE WHEN NEW.admin_observation IS DISTINCT FROM OLD.admin_observation THEN NEW.admin_observation::text ELSE s.bmcrf_admin_observation__c END,
        bmcrf_approval_observation__c = CASE WHEN NEW.approval_observation IS DISTINCT FROM OLD.approval_observation THEN NEW.approval_observation::text ELSE s.bmcrf_approval_observation__c END,
        bmcrf_attachmentname_before_change__c = CASE WHEN NEW.attachment_name_before_change IS DISTINCT FROM OLD.attachment_name_before_change THEN NEW.attachment_name_before_change::text ELSE s.bmcrf_attachmentname_before_change__c END,
        bmcrf_credit_note_comments__c = CASE WHEN NEW.credit_note_comments IS DISTINCT FROM OLD.credit_note_comments THEN NEW.credit_note_comments::text ELSE s.bmcrf_credit_note_comments__c END,
        bmcrf_distribution_type__c = CASE WHEN NEW.distribution_type IS DISTINCT FROM OLD.distribution_type THEN NEW.distribution_type::text ELSE s.bmcrf_distribution_type__c END,
        bmcrf_notes__c = CASE WHEN NEW.notes IS DISTINCT FROM OLD.notes THEN NEW.notes::text ELSE s.bmcrf_notes__c END,
        bmcrf_observation__c = CASE WHEN NEW.observation IS DISTINCT FROM OLD.observation THEN NEW.observation::text ELSE s.bmcrf_observation__c END,
        bmcrf_reject_observation__c = CASE WHEN NEW.reject_observation IS DISTINCT FROM OLD.reject_observation THEN NEW.reject_observation::text ELSE s.bmcrf_reject_observation__c END,
        bmcrf_clientemail__c = CASE WHEN NEW.client_email IS DISTINCT FROM OLD.client_email THEN NEW.client_email::text ELSE s.bmcrf_clientemail__c END,
        bmcrf_admin_approved_date__c = CASE WHEN NEW.admin_approved_date IS DISTINCT FROM OLD.admin_approved_date THEN (to_char(NEW.admin_approved_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.bmcrf_admin_approved_date__c END,
        bmcrf_approval_date__c = CASE WHEN NEW.approval_date IS DISTINCT FROM OLD.approval_date THEN (to_char(NEW.approval_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.bmcrf_approval_date__c END,
        bmcrf_cae_expiration_date__c = CASE WHEN NEW.cae_expiration_date IS DISTINCT FROM OLD.cae_expiration_date THEN (to_char(NEW.cae_expiration_date, 'YYYY-MM-DD'))::date ELSE s.bmcrf_cae_expiration_date__c END,
        bmcrf_processed_date__c = CASE WHEN NEW.processed_date IS DISTINCT FROM OLD.processed_date THEN (to_char(NEW.processed_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.bmcrf_processed_date__c END,
        bmcrf_rejection_date__c = CASE WHEN NEW.rejection_date IS DISTINCT FROM OLD.rejection_date THEN (to_char(NEW.rejection_date AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.bmcrf_rejection_date__c END,
        bmcrf_due_date_invoice__c = CASE WHEN NEW.due_date_invoice IS DISTINCT FROM OLD.due_date_invoice THEN (to_char(NEW.due_date_invoice, 'YYYY-MM-DD'))::date ELSE s.bmcrf_due_date_invoice__c END,
        bmcrf_cae_number__c = CASE WHEN NEW.cae_number IS DISTINCT FROM OLD.cae_number THEN (NEW.cae_number::text)::numeric(15,0) ELSE s.bmcrf_cae_number__c END,
        bmcrf_exchange_rate__c = CASE WHEN NEW.exchange_rate IS DISTINCT FROM OLD.exchange_rate THEN (NEW.exchange_rate::text)::numeric(18,2) ELSE s.bmcrf_exchange_rate__c END,
        bmcrf_payment_terms__c = CASE WHEN NEW.payment_term IS DISTINCT FROM OLD.payment_term THEN (NEW.payment_term::text)::numeric(18,0) ELSE s.bmcrf_payment_terms__c END,
        bmcrf_cantidad__c = CASE WHEN NEW.cantidad IS DISTINCT FROM OLD.cantidad THEN (NEW.cantidad::text)::numeric(18,0) ELSE s.bmcrf_cantidad__c END,
        bmcrf_boortmal_invoice__c = CASE WHEN NEW.is_boortmal_invoice IS DISTINCT FROM OLD.is_boortmal_invoice THEN (CASE WHEN NEW.is_boortmal_invoice THEN 'true' WHEN NOT NEW.is_boortmal_invoice THEN 'false' END)::boolean ELSE s.bmcrf_boortmal_invoice__c END,
        bu_employee_approver_done__c = CASE WHEN NEW.bu_employee_approver_done IS DISTINCT FROM OLD.bu_employee_approver_done THEN (CASE WHEN NEW.bu_employee_approver_done THEN 'true' WHEN NOT NEW.bu_employee_approver_done THEN 'false' END)::boolean ELSE s.bu_employee_approver_done__c END,
        bmcrf_distribution__c = CASE WHEN NEW.is_distribution IS DISTINCT FROM OLD.is_distribution THEN (CASE WHEN NEW.is_distribution THEN 'true' WHEN NOT NEW.is_distribution THEN 'false' END)::boolean ELSE s.bmcrf_distribution__c END,
        bmcrf_downloaded_invoice__c = CASE WHEN NEW.is_downloaded_invoice IS DISTINCT FROM OLD.is_downloaded_invoice THEN (CASE WHEN NEW.is_downloaded_invoice THEN 'true' WHEN NOT NEW.is_downloaded_invoice THEN 'false' END)::boolean ELSE s.bmcrf_downloaded_invoice__c END,
        bmcrf_have_po__c = CASE WHEN NEW.has_po IS DISTINCT FROM OLD.has_po THEN (CASE WHEN NEW.has_po THEN 'true' WHEN NOT NEW.has_po THEN 'false' END)::boolean ELSE s.bmcrf_have_po__c END,
        bmcrf_high_priority__c = CASE WHEN NEW.is_high_priority IS DISTINCT FROM OLD.is_high_priority THEN (CASE WHEN NEW.is_high_priority THEN 'true' WHEN NOT NEW.is_high_priority THEN 'false' END)::boolean ELSE s.bmcrf_high_priority__c END,
        bmcrf_invoice_paid__c = CASE WHEN NEW.is_invoice_paid IS DISTINCT FROM OLD.is_invoice_paid THEN (CASE WHEN NEW.is_invoice_paid THEN 'true' WHEN NOT NEW.is_invoice_paid THEN 'false' END)::boolean ELSE s.bmcrf_invoice_paid__c END,
        bmcrf_need_approval__c = CASE WHEN NEW.need_approval IS DISTINCT FROM OLD.need_approval THEN (CASE WHEN NEW.need_approval THEN 'true' WHEN NOT NEW.need_approval THEN 'false' END)::boolean ELSE s.bmcrf_need_approval__c END,
        bmcrf_po_attached__c = CASE WHEN NEW.po_attached IS DISTINCT FROM OLD.po_attached THEN (CASE WHEN NEW.po_attached THEN 'true' WHEN NOT NEW.po_attached THEN 'false' END)::boolean ELSE s.bmcrf_po_attached__c END,
        bmcrf_gp_vipcontroldone__c = CASE WHEN NEW.vip_control_done IS DISTINCT FROM OLD.vip_control_done THEN (CASE WHEN NEW.vip_control_done THEN 'true' WHEN NOT NEW.vip_control_done THEN 'false' END)::boolean ELSE s.bmcrf_gp_vipcontroldone__c END,
        createddate = CASE WHEN NEW.created_at IS DISTINCT FROM OLD.created_at THEN (to_char(NEW.created_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.createddate END,
        lastmodifieddate = CASE WHEN NEW.updated_at IS DISTINCT FROM OLD.updated_at THEN (to_char(NEW.updated_at AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0) ELSE s.lastmodifieddate END
    WHERE s.id = OLD.sf_id;
    UPDATE latam.gp_invoice_app a SET
        module_id = CASE WHEN NEW.module_id IS DISTINCT FROM OLD.module_id THEN NEW.module_id ELSE a.module_id END,
        team_id = CASE WHEN NEW.team_id IS DISTINCT FROM OLD.team_id THEN NEW.team_id ELSE a.team_id END,
        assigned_user_id = CASE WHEN NEW.assigned_user_id IS DISTINCT FROM OLD.assigned_user_id THEN NEW.assigned_user_id ELSE a.assigned_user_id END,
        created_by = CASE WHEN NEW.created_by IS DISTINCT FROM OLD.created_by THEN NEW.created_by ELSE a.created_by END,
        updated_by = CASE WHEN NEW.updated_by IS DISTINCT FROM OLD.updated_by THEN NEW.updated_by ELSE a.updated_by END,
        row_version = CASE WHEN NEW.row_version IS DISTINCT FROM OLD.row_version THEN NEW.row_version ELSE a.row_version END,
        stage = CASE WHEN NEW.stage IS DISTINCT FROM OLD.stage THEN NEW.stage ELSE a.stage END,
        updated_at = now()
    WHERE a.sf_id = OLD.sf_id;
    v_old := to_jsonb(OLD);
    SELECT * INTO NEW FROM latam.vw_gpp_invoices WHERE sf_id = OLD.sf_id;
    PERFORM latam.ufn_invoice_audit_record('gpp', 'UPDATE', v_old, to_jsonb(NEW));
    RETURN NEW;
END;
$$;
