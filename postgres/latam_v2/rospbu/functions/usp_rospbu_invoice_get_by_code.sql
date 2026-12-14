-- =====================================================================
-- "LATAM_V2".usp_rospbu_invoice_get_by_code - one ROSPBU invoice with its detail columns
-- (port of rospbu.usp_invoice_get_by_code)
-- Request:  p_invoice_code (rospbu_invoice."Name")
-- Response: SETOF udt_rospbu_invoice_detail_result (0 or 1 row): invoice (udt_invoice_result), attachments '[]',
--           line_items '[]' (no LATAM_V2 table), source_email (udt_invoice_email_result rebuilt from the invoice:
--           from = "ROSPBU_Client_Email__c", to = "ROSPBU_toEmailAddress__c", cc = "ROSPBU_ccAddress__c",
--           subject = "ROSPBU_Email_Subject__c", body = "ROSPBU_Email_Description__c", received = "CreatedDate";
--           NULL when the invoice has no email data), rospbu_fields (ufn_rospbu_invoice_fields).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_rospbu_invoice_get_by_code(p_invoice_code text)
RETURNS SETOF "LATAM_V2".udt_rospbu_invoice_detail_result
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
        CASE WHEN coalesce(i."ROSPBU_Client_Email__c", i."ROSPBU_Email_Subject__c", i."ROSPBU_Email_Description__c",
                           i."ROSPBU_toEmailAddress__c") IS NOT NULL THEN
            to_jsonb(ROW(
                i."Id",
                NULL,
                NULL,
                coalesce(i."ROSPBU_Client_Email__c", ''),
                coalesce(i."ROSPBU_toEmailAddress__c", ''),
                i."ROSPBU_ccAddress__c",
                coalesce(i."ROSPBU_Email_Subject__c", ''),
                i."ROSPBU_Email_Description__c",
                coalesce(v.email_reception_date, i."CreatedDate", i.app_created_at),
                '[]'::jsonb
            )::"LATAM_V2".udt_invoice_email_result)
        END,
        "LATAM_V2".ufn_rospbu_invoice_fields(v.id)
    FROM "LATAM_V2".vw_rospbu_invoice_summary v
    JOIN "LATAM_V2".rospbu_invoice i ON i."Id" = v.id
    WHERE v.invoice_code = p_invoice_code
    ORDER BY i."CreatedDate" DESC NULLS LAST, v.id
    LIMIT 1;
$$;
