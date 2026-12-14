-- =====================================================================
-- "LATAM_V2".usp_sjo_invoice_get_by_code - one SJO invoice with its detail columns (port of sjo.usp_invoice_get_by_code).
-- attachments / line_items: always '[]' (no LATAM_V2 table; the backend answers those routes with 501).
-- source_email: rebuilt from the invoice's email columns (udt_invoice_email_result), NULL when the invoice has
--   no email data: id = "Id", from_address = "SJO_Client_Email__c", subject = "SJO_Email_Subject__c",
--   body_text = "SJO_Email_Description__c" (else "SJO_Html_Email_Description__c" without tags),
--   received_at = reception date ("SJO_Fecha_de_recibido__c") else "CreatedDate"; message_id / from_name /
--   to_addresses / cc_addresses NULL (SJO has no such columns); attachments '[]'.
-- Request:  p_invoice_code = sjo_invoice."Name"
-- Response: SETOF "LATAM_V2".udt_sjo_invoice_detail_result (no row = not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_invoice_get_by_code(p_invoice_code text)
RETURNS SETOF "LATAM_V2".udt_sjo_invoice_detail_result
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
            v.updated_by, v.updated_by_name, v.is_manual
        )::"LATAM_V2".udt_invoice_result),
        '[]'::jsonb,
        '[]'::jsonb,
        CASE WHEN coalesce(btrim(i."SJO_Email_Subject__c"), '') <> ''
               OR coalesce(btrim(i."SJO_Email_Description__c"), '') <> ''
               OR coalesce(btrim(i."SJO_Html_Email_Description__c"), '') <> ''
               OR coalesce(btrim(i."SJO_Client_Email__c"), '') <> ''
        THEN to_jsonb(ROW(
                 i."Id",
                 NULL,
                 NULL,
                 nullif(btrim(i."SJO_Client_Email__c"), ''),
                 NULL,
                 NULL,
                 left(coalesce(i."SJO_Email_Subject__c", ''), 1000),
                 coalesce(nullif(btrim(i."SJO_Email_Description__c"), ''),
                          nullif(btrim(regexp_replace(i."SJO_Html_Email_Description__c", '<[^>]*>', ' ', 'g')), '')),
                 coalesce("LATAM_V2".ufn_sjo_as_date(i."SJO_Fecha_de_recibido__c")::timestamptz, i."CreatedDate", i.app_created_at),
                 '[]'::jsonb
             )::"LATAM_V2".udt_invoice_email_result)
        END,
        "LATAM_V2".ufn_sjo_invoice_fields(v.id)
    FROM "LATAM_V2".vw_sjo_invoice_summary v
    JOIN "LATAM_V2".sjo_invoice i ON i."Id" = v.id
    WHERE v.invoice_code = p_invoice_code
    ORDER BY v.id
    LIMIT 1;
$$;
