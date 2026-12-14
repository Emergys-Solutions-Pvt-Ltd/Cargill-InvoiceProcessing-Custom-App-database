-- =====================================================================
-- "LATAM_V2".usp_gp_invoice_get_by_code - GP Invoice Details in one round trip (old gpp.usp_invoice_get_by_code)
-- Request:  p_invoice_code (gp_invoice."Name")
-- Response: SETOF "LATAM_V2".udt_gp_invoice_detail_result (no row when the invoice does not exist / is deleted):
--   invoice      "LATAM_V2".udt_invoice_result from vw_gp_invoice_summary
--   attachments  '[]', line_items '[]' (no LATAM_V2 table)
--   source_email "LATAM_V2".udt_invoice_email_result rebuilt from the invoice's email columns
--                ("BMCRF_EmailSubject__c", "BMCRF_EmailDescription__c", "BMCRF_ClientEmail__c",
--                "BMCRF_toEmailAddress__c", "BMCRF_ccAddress__c", "BMCRF_Email_Reception_Date__c");
--                NULL when the invoice has none of them. id = the invoice "Id", attachments '[]'.
--   ccpps        array of "LATAM_V2".udt_gp_ccpp_result (gp_ccpp, by "Id")
--   sf_fields    "LATAM_V2".udt_gp_invoice_sf_fields_result (columns of gp_invoice, see mapping/gp.md)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_invoice_get_by_code(p_invoice_code text)
RETURNS SETOF "LATAM_V2".udt_gp_invoice_detail_result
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
        CASE WHEN coalesce(nullif(btrim(sf."BMCRF_EmailSubject__c"), ''), nullif(btrim(sf."BMCRF_EmailDescription__c"), ''),
                           nullif(btrim(sf."BMCRF_ClientEmail__c"), ''), nullif(btrim(sf."BMCRF_toEmailAddress__c"), '')) IS NOT NULL
             THEN to_jsonb(ROW(
                      sf."Id", NULL, NULL,
                      coalesce(sf."BMCRF_ClientEmail__c", ''),
                      coalesce(sf."BMCRF_toEmailAddress__c", ''),
                      sf."BMCRF_ccAddress__c",
                      coalesce(sf."BMCRF_EmailSubject__c", ''),
                      sf."BMCRF_EmailDescription__c",
                      coalesce(v.email_reception_date, sf."CreatedDate", sf.app_created_at),
                      '[]'::jsonb
                  )::"LATAM_V2".udt_invoice_email_result)
        END,
        coalesce((
            SELECT jsonb_agg(to_jsonb(c) ORDER BY c.id)
            FROM "LATAM_V2".ufn_gp_ccpp_rows(v.id, NULL) c
        ), '[]'::jsonb),
        to_jsonb(ROW(
            sf."BMC_1_and_2_Invoice_number_cancel__c", sf."BMCRF_1_Invoice_Number_Cancel__c", sf."BMCRF_2_Invoice_Number_Cancel__c",
            sf."BMCRF_AB_Number__c", sf."BMCRF_Accounting_Register__c", sf."BMCRF_Code_of_Imputation__c",
            sf."BMCRF_Code_of_Imputation_Str__c", sf."BMCRF_Computation__c", sf."BMCRF_Cost_center__c",
            sf."BMCRF_JDE_Number__c", sf."BMCRF_Nro_de_O6__c", sf."BMCRF_PO_Number__c", sf."BMCRF_CE_Number__c",
            sf."OwnerId", sf."BMCRF_User__c", sf."BMCRF_Aprobacion_ajuste__c", sf."BMCRF_Branch_Plant__c",
            sf."BMCRF_Center__c", sf."BMCRF_Code_Type__c", sf."BMCRF_DREI__c", sf."BMCRF_Doc_ajuste__c",
            sf."BMCRF_Inst_Payment__c", sf."BMCRF_Invoice_Type__c", sf."BMCRF_Order_Tyoe__c",
            sf."BMCRF_Pending_reason__c", sf."BMCRF_Reject_reason__c", sf."BMCRF_Subprocess__c",
            coalesce(sf."BMCRF_Code_Area__c", sf."BMCRF_Area__c"), sf."BMCRF_CBS_Observation__c",
            sf."BMCRF_Computation_Formula__c", coalesce(sf."BMCRF_Code_Expense_Type__c", sf."BMCRF_Expense_Type__c"),
            sf."BMCRF_Admin_Observation__c", sf."BMCRF_Approval_Observation__c",
            sf."BMCRF_AttachmentName_before_change__c", sf."BMCRF_Credit_Note_Comments__c",
            sf."BMCRF_Distribution_Type__c", sf."BMCRF_Notes__c", sf."BMCRF_Observation__c",
            sf."BMCRF_Reject_observation__c", sf."BMCRF_ClientEmail__c",
            "LATAM_V2".ufn_gp_to_timestamptz(sf."BMCRF_Admin_Approved_Date__c"),
            "LATAM_V2".ufn_gp_to_timestamptz(sf."BMCRF_Approval_Date__c"),
            "LATAM_V2".ufn_gp_to_date(sf."BMCRF_CAE_Expiration_Date__c"),
            "LATAM_V2".ufn_gp_to_timestamptz(sf."BMCRF_Processed_Date__c"),
            "LATAM_V2".ufn_gp_to_timestamptz(sf."BMCRF_Rejection_Date__c"),
            sf."BMCRF_CAE_Number__c", sf."BMCRF_Exchange_Rate__c", sf."BMCRF_Payment_Terms__c",
            coalesce(sf."BMCRF_Boortmal_Invoice__c", false), coalesce(sf."BU_Employee_Approver_Done__c", false),
            coalesce(sf."BMCRF_Distribution__c", false), coalesce(sf."BMCRF_Downloaded_Invoice__c", false),
            coalesce(sf."BMCRF_Have_PO__c", false), coalesce(sf."BMCRF_High_Priority__c", false),
            coalesce(sf."BMCRF_Invoice_Paid__c", false), coalesce(sf."BMCRF_Need_Approval__c", false),
            coalesce(sf."BMCRF_PO_Attached__c", false), coalesce(sf."BMCRF_GP_VIPControlDone__c", false),
            coalesce(sf."LastModifiedDate", sf."CreatedDate", sf.app_created_at),
            sf."BMCRF_Cantidad__c", coalesce(sf."BMCRF_Code_Description__c", sf."BMCRF_Description__c"),
            sf."BMCRF_CUIT__c", "LATAM_V2".ufn_gp_to_date(sf."BMCRF_Due_Date_Invoice__c"), sf."BMCRF_Producto__c"
        )::"LATAM_V2".udt_gp_invoice_sf_fields_result)
    FROM "LATAM_V2".vw_gp_invoice_summary v
    JOIN "LATAM_V2".gp_invoice sf ON sf."Id" = v.id
    WHERE v.invoice_code = p_invoice_code;
$$;
