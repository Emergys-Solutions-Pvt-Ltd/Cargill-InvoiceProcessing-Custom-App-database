-- =====================================================================
-- "LATAM_V2".vw_gp_invoice_summary - GP invoices in the shape of the old gpp.vw_invoice_summary
-- (same column names and order; used by the GP invoice functions and by reports / saved views).
-- Source: "LATAM_V2".gp_invoice (+ rospbu_cuit for the vendor, application_master for the module).
-- Soft-deleted rows (app_deleted_at set or "IsDeleted") are excluded.
--   id / invoice_code       "Id" / "Name"
--   vendor_name / cuit      ROS CUIT lookup ("BMCRF_CUIT__c" -> rospbu_cuit), falling back to the
--                           formula columns "BMCRF_Vendor_Name__c" / "BMCRF_CUIT_Formula__c" kept on the invoice
--   process_name            "BMCRF_Change_Process__c"; origin_name / destination_name "BMCRF_Origin__c" /
--                           "BMCRF_Destination__c" (text picklists, no ids: process_id / *_city_id are NULL)
--   team_*                  NULL: gp_invoice has no team column (see gp/functions/usp_gp_invoice_send_to_previous_team.sql)
--   pdf_*                   NULL: no attachment table
--   reception_date          "BMCRF_Reception_Date_Time__c", else the creation date (the old column was NOT NULL)
--   updated_by(_name)       NULL: no app_updated_by column ("LastModifiedById" is a Salesforce id)
--   is_manual               created by the app ("Id" LIKE 'APP%')
--   module_id               application_master.app_id of GP
-- =====================================================================
CREATE OR REPLACE VIEW "LATAM_V2".vw_gp_invoice_summary AS
SELECT
    i."Id"::varchar(18)                                                         AS id,
    i."Name"::varchar(255)                                                      AS invoice_code,
    "LATAM_V2".ufn_module_slug(a.app_code)                                      AS module_slug,
    a.app_code::varchar(30)                                                     AS invoice_prefix,
    a.app_code::varchar(50)                                                     AS application_code,
    NULL::varchar(30)                                                           AS invoice_1a,
    NULL::varchar(30)                                                           AS invoice_2a,
    i."BMCRF_1_Invoice_Number__c"::varchar(50)                                  AS first_invoice_number,
    i."BMCRF_2_Invoice_Number__c"::varchar(50)                                  AS second_invoice_number,
    "LATAM_V2".ufn_gp_to_date(i."BMCRF_Invoice_Date__c")                        AS invoice_date,
    NULL::integer                                                               AS expiry_days,
    NULL::timestamp(0) with time zone                                           AS invoice_expiry_date,
    false                                                                       AS support_team,
    NULL::varchar(255)                                                          AS pre_settlement_number,
    coalesce(i."BMCRF_Credit_Note__c", false)                                   AS credit_note,
    i."BMCRF_Invoice_currency__c"::varchar(255)                                 AS currency_code,
    i."BMCRF_Invoice_Total__c"::numeric(18,2)                                   AS amount,
    NULL::numeric(18,2)                                                         AS invoice_subtotal,
    NULL::numeric(18,2)                                                         AS invoice_subtotal_with_tax,
    i."BMCRF_Status__c"::varchar(255)                                           AS status,
    coalesce("LATAM_V2".ufn_gp_to_date(i."BMCRF_Reception_Date_Time__c"),
             i."CreatedDate"::date, i.app_created_at::date)                     AS reception_date,
    "LATAM_V2".ufn_gp_to_timestamptz(i."BMCRF_Email_Reception_Date__c")         AS email_reception_date,
    coalesce(c."ROSPBU_Vendor_Name__c", i."BMCRF_Vendor_Name__c")::varchar(255) AS vendor_name,
    coalesce(c."Name", i."BMCRF_CUIT_Formula__c")::varchar(255)                 AS cuit,
    i."BMCRF_Country_Station__c"::varchar(255)                                  AS country_station,
    NULL::uuid                                                                  AS pdf_attachment_id,
    NULL::varchar(255)                                                          AS pdf_file_name,
    NULL::varchar(255)                                                          AS pdf_title,
    NULL::varchar(100)                                                          AS pdf_mime_type,
    NULL::uuid                                                                  AS process_id,
    i."BMCRF_Change_Process__c"::varchar(255)                                   AS process_name,
    NULL::uuid                                                                  AS origin_city_id,
    i."BMCRF_Origin__c"::varchar(255)                                           AS origin_name,
    NULL::uuid                                                                  AS destination_city_id,
    i."BMCRF_Destination__c"::varchar(255)                                      AS destination_name,
    NULL::uuid                                                                  AS team_id,
    NULL::varchar(255)                                                          AS team_name,
    "LATAM_V2".ufn_as_uuid(i."BMCRF_Assigned_User__c")                          AS assigned_user_id,
    "LATAM_V2".ufn_user_name(i."BMCRF_Assigned_User__c")                        AS assigned_user_name,
    i."BMCRF_Claim_Number__c"::numeric(18,2)                                    AS claim_number,
    i."BMCRF_Additional_Info__c"::text                                          AS additional_info,
    i."ID_Filenet__c"::varchar(255)                                             AS filenet_id,
    "LATAM_V2".ufn_as_uuid(i.app_created_by)                                    AS created_by,
    coalesce("LATAM_V2".ufn_user_name(i.app_created_by),
             i."BMCRF_CreatedBy_Name__c")::varchar(255)                         AS created_by_name,
    NULL::uuid                                                                  AS updated_by,
    NULL::varchar(255)                                                          AS updated_by_name,
    (i."Id" LIKE 'APP%')                                                        AS is_manual,
    a.app_id                                                                    AS module_id
FROM "LATAM_V2".gp_invoice i
JOIN "LATAM_V2".application_master a ON a.app_id = "LATAM_V2".ufn_app_id('GP')
LEFT JOIN "LATAM_V2".rospbu_cuit c ON c."Id" = i."BMCRF_CUIT__c"
WHERE i.app_deleted_at IS NULL
  AND NOT coalesce(i."IsDeleted", false);
