-- =====================================================================
-- Test: latam_v3.usp_sjo_invoice_get_by_code returns the stored SJO detail values (sjo_details) - H-PO-PD-008.
-- Runs inside a transaction that is rolled back. Needs the seed invoices (INV-SJO-9012).
-- =====================================================================
BEGIN;
DO $$
DECLARE
    v_id   uuid := (SELECT id FROM latam_v3.sjo_invoices WHERE invoice_code = 'INV-SJO-9012');
    v_user uuid := (SELECT id FROM latam_v3.app_auth_users WHERE email = 'wft.sjo.coder@example.test');
    v_d    jsonb;
    v_l    jsonb;
BEGIN
    ASSERT v_id IS NOT NULL AND v_user IS NOT NULL, 'seed data missing';

    -- empty values: every key present, all null
    SELECT sjo_details INTO v_d FROM latam_v3.usp_sjo_invoice_get_by_code('INV-SJO-9012');
    ASSERT v_d IS NOT NULL AND (SELECT count(*) FROM jsonb_object_keys(v_d)) = 27, 'sjo_details: 27 keys';
    ASSERT v_d -> 'coding_user' = 'null'::jsonb AND v_d -> 'document_type' = 'null'::jsonb, 'sjo_details: empty values are null';

    UPDATE latam_v3.sjo_invoices SET document_type = 'Factura', sub_process = 'Sub1', of_number = 12345, general_comment = 'gc',
           exception_category = 'EC', exception_comment = 'ex', pending_exception_comment = 'pex', rejection_category = 'RC',
           reject_reason = 'rr', approver_comments = 'ac', numero_documento = 'D-1', instruction = 'ins', payment_term = 30,
           payment_instrument = 'PI', cuit_due_date = '2026-12-31', rfc_receptor = 'RFC', receiving_company = 'RCV', folio = 'F1',
           invoice_subtotal = 100.5, payment_form = 3, payment_method = 'PM', status_ap = 'AP', onbase_folder = 'OB',
           bu_user_id = v_user, coding_user_id = v_user, approver_id = v_user, of_approver_id = v_user
     WHERE id = v_id;

    SELECT sjo_details, sjo_fields INTO v_d, v_l FROM latam_v3.usp_sjo_invoice_get_by_code('INV-SJO-9012');
    ASSERT v_d ->> 'document_type' = 'Factura' AND (v_d ->> 'of_number')::numeric = 12345 AND v_d ->> 'cuit_due_date' = '2026-12-31', 'sjo_details: values';
    ASSERT v_d ->> 'folio' = 'F1' AND (v_d ->> 'invoice_subtotal')::numeric = 100.5 AND v_d ->> 'onbase_folder' = 'OB', 'sjo_details: On Base panel';
    ASSERT (v_d -> 'coding_user' ->> 'id')::uuid = v_user AND v_d -> 'bu_user' ->> 'name' IS NOT NULL
       AND (v_d -> 'approver' ->> 'id')::uuid = v_user AND (v_d -> 'of_approver' ->> 'id')::uuid = v_user, 'sjo_details: users as {id, name}';

    -- the list and the old sjo_fields keep their shape (no detail values)
    ASSERT NOT EXISTS (SELECT 1 FROM pg_attribute WHERE attrelid = 'latam_v3.udt_sjo_invoice_list_result'::regtype::text::regclass AND attname = 'sjo_details' AND NOT attisdropped), 'list result has no sjo_details';
    ASSERT NOT (coalesce(v_l, '{}'::jsonb) ? 'document_type'), 'sjo_fields: unchanged (no detail values)';
    ASSERT latam_v3.ufn_invoice_sjo_details(gen_random_uuid()) IS NULL, 'unknown invoice: NULL';

    RAISE NOTICE 'test_sjo_detail_values: all assertions passed';
END;
$$;
ROLLBACK;
