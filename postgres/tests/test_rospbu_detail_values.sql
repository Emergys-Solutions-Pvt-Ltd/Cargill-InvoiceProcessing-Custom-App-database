-- =====================================================================
-- Test: latam_v3.usp_rospbu_invoice_get_by_code returns the stored ROSPBU detail values (rospbu_details) - H-PB-PD-001.
-- Runs inside a transaction that is rolled back. Needs the seed invoices (INV-ROSPBU-9006) and the wft.ros.coder user.
-- =====================================================================
BEGIN;
DO $$
DECLARE
    v_id   uuid := (SELECT id FROM latam_v3.rospbu_invoices WHERE invoice_code = 'INV-ROSPBU-9006');
    v_user uuid := (SELECT id FROM latam_v3.app_auth_users WHERE email = 'wft.ros.coder@example.test');
    v_d    jsonb;
    v_f    jsonb;
BEGIN
    IF v_id IS NULL OR v_user IS NULL THEN
        RAISE NOTICE 'ROSPBU workflow test data missing: test_rospbu_detail_values skipped';
        RETURN;
    END IF;
    SELECT rospbu_details INTO v_d FROM latam_v3.usp_rospbu_invoice_get_by_code('INV-ROSPBU-9006');
    ASSERT v_d IS NOT NULL AND (SELECT count(*) FROM jsonb_object_keys(v_d)) = 45, 'rospbu_details: 45 keys';
    ASSERT v_d -> 'coding_user' = 'null'::jsonb OR v_d -> 'coding_user' IS NOT NULL, 'rospbu_details: user keys present';

    UPDATE latam_v3.rospbu_invoices SET document_type = 'Factura', sub_process = 'Sub1', record_type = 'RT', exception_category = 'EC',
           exception_comment = 'ex', pending_exception_comment = 'pex', rejection_category = 'RC', reject_reason = 'rr', approver_comments = 'ac',
           flow_turn_down = true, urgent = true, is_exception = true, is_pending_exception = true, contains_vat = true, advance_payment = true,
           advance_number = 'A1', authorization_code = 'AC1', control_code = 'CC1', exempt_amount = 5.5, discount_amount = 2,
           accounting_account = 'ACC', ab_number = 'AB1', cuit_ab_number = 'CAB1', client_email = 'c@example.test', email_subject = 'subj',
           receiving_company = 'RC', service_request_id = 'SR1',
           of_number = 777, payment_term = 30, benef_alternativo = 'Si', benef_alternativo_name = 'Ben', of_approver_1_id = v_user, of_approver_10_id = v_user,
           bu_user_id = v_user, coding_user_id = v_user, approver_id = v_user, user_id = v_user
     WHERE id = v_id;

    SELECT rospbu_details, rospbu_fields INTO v_d, v_f FROM latam_v3.usp_rospbu_invoice_get_by_code('INV-ROSPBU-9006');
    ASSERT v_d ->> 'document_type' = 'Factura' AND (v_d ->> 'urgent')::boolean AND (v_d ->> 'contains_vat')::boolean, 'rospbu_details: values';
    ASSERT (v_d ->> 'exempt_amount')::numeric = 5.5 AND v_d ->> 'authorization_code' = 'AC1' AND v_d ->> 'service_request_id' = 'SR1', 'rospbu_details: numbers / codes';
    ASSERT (v_d -> 'coding_user' ->> 'id')::uuid = v_user AND v_d -> 'bu_user' ->> 'name' IS NOT NULL
       AND (v_d -> 'approver' ->> 'id')::uuid = v_user AND (v_d -> 'user' ->> 'id')::uuid = v_user, 'rospbu_details: users as {id, name}';
    ASSERT (v_d ->> 'of_number')::numeric = 777 AND (v_d ->> 'payment_term')::numeric = 30 AND v_d ->> 'benef_alternativo' = 'Si'
       AND (v_d -> 'of_approver_1' ->> 'id')::uuid = v_user AND (v_d -> 'of_approver_10' ->> 'id')::uuid = v_user
       AND v_d -> 'of_approver_5' = 'null'::jsonb, 'rospbu_details: OF number, payment term, Benef., OF approvers';
    -- rospbu_fields and the list keep their shape
    ASSERT NOT (v_f ? 'document_type'), 'rospbu_fields: unchanged (no detail values)';
    ASSERT NOT EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'latam_v3.udt_rospbu_invoice_list_result'::regtype::text::regclass
                       AND attname = 'rospbu_details' AND NOT attisdropped), 'list result has no rospbu_details';
    ASSERT latam_v3.ufn_invoice_rospbu_details(gen_random_uuid()) IS NULL, 'unknown invoice: NULL';
    RAISE NOTICE 'test_rospbu_detail_values: all assertions passed';
END;
$$;
ROLLBACK;
