-- GENERATED from common/invoices/templates/procedures/usp_invoice_get_by_code.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.usp_rospbu_invoice_get_by_code - ROSPBU Invoice Detail screen in one round trip
-- Request:  p_invoice_code, e.g. 'INV-ROSPBU-1015' (unique within ROSPBU)
-- Response: SETOF latam_v3.udt_rospbu_invoice_detail_result (no row when not found):
--             invoice      = latam_v3.udt_invoice_result
--             attachments  = latam_v3.udt_attachment_result[] (primary first)
--             line_items   = latam_v3.udt_line_item_result[]
--             source_email = latam_v3.udt_invoice_email_result (NULL when not received by email)

--             rospbu_fields = latam_v3.ufn_invoice_rospbu_fields (ROSPBU Invoice Edit fields)
--             rospbu_details = latam_v3.udt_invoice_rospbu_details_result (stored detail values; detail only)

-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_invoice_get_by_code(p_invoice_code text)
RETURNS SETOF latam_v3.udt_rospbu_invoice_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT
        to_jsonb(ROW(
            v.id, v.invoice_code, v.module_slug, v.invoice_prefix, v.application_code, v.invoice_1a, v.invoice_2a,
            v.first_invoice_number, v.second_invoice_number, v.invoice_date, v.expiry_days, v.invoice_expiry_date,
            v.support_team, v.pre_settlement_number, v.credit_note, v.currency_code, v.amount, v.invoice_subtotal,
            v.invoice_subtotal_with_tax, v.status, v.reception_date, v.email_reception_date, v.vendor_name, v.cuit,
            v.country_station, v.pdf_attachment_id, v.pdf_file_name, v.pdf_title, v.pdf_mime_type,
            v.process_id, v.process_name, v.origin_city_id, v.origin_name, v.destination_city_id,
            v.destination_name, v.team_id, v.team_name, v.assigned_user_id, v.assigned_user_name,
            v.claim_number, v.additional_info, v.filenet_id, v.created_by, v.created_by_name,
            v.updated_by, v.updated_by_name, v.is_manual, v.row_version, v.stage
        )::latam_v3.udt_invoice_result),
        coalesce((
            SELECT jsonb_agg(to_jsonb(ROW(
                       att.id, att.invoice_id, att.file_name, att.title, att.category, att.mime_type, att.size_bytes,
                       att.storage_path, att.is_primary, att.uploaded_at, v.application_code,
                       att.storage_provider, att.storage_bucket, att.content_sha256
                   )::latam_v3.udt_attachment_result) ORDER BY att.is_primary DESC, att.id)
            FROM latam_v3.invoice_attachments att WHERE att.app_code = 'rospbu' AND att.invoice_id = v.id
        ), '[]'::jsonb),
        coalesce((
            SELECT jsonb_agg(to_jsonb(ROW(
                       li.line_no, li.code, li.description, li.quantity, li.unit_of_measure, li.unit_price,
                       li.discount, li.subtotal, li.vat_rate, li.subtotal_with_vat
                   )::latam_v3.udt_line_item_result) ORDER BY li.line_no)
            FROM latam_v3.rospbu_invoice_line_items li WHERE li.invoice_id = v.id
        ), '[]'::jsonb),
        (
            SELECT to_jsonb(ROW(
                       e.id, e.message_id, e.from_name, e.from_address, e.to_addresses, e.cc_addresses,
                       e.subject, e.body_text, e.received_at,
                       coalesce((
                           SELECT jsonb_agg(to_jsonb(ROW(
                                      att.id, att.invoice_id, att.file_name, att.title, att.category, att.mime_type,
                                      att.size_bytes, att.storage_path, att.is_primary, att.uploaded_at, v.application_code,
                                      att.storage_provider, att.storage_bucket, att.content_sha256
                                  )::latam_v3.udt_attachment_result) ORDER BY att.is_primary DESC, att.id)
                           FROM latam_v3.invoice_attachments att WHERE att.app_code = 'rospbu' AND att.source_email_id = e.id
                       ), '[]'::jsonb)
                   )::latam_v3.udt_invoice_email_result)
            FROM latam_v3.rospbu_invoice_source_emails e WHERE e.invoice_id = v.id
        ),
        latam_v3.ufn_invoice_rospbu_fields(v.id),
        latam_v3.ufn_invoice_rospbu_details(v.id)
    FROM latam_v3.vw_rospbu_invoice_summary v
    WHERE v.invoice_code = p_invoice_code;
$$;
