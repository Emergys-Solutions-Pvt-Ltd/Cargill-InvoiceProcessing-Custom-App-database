-- =====================================================================
-- "LATAM_V2".vw_sjo_invoice_summary - compatibility view of LATAM_V2.sjo_invoice with the SAME columns, in the
-- same order, as the old sjo.vw_invoice_summary (all "LATAM_V2".udt_invoice_result columns + module_id).
-- Used by usp_sjo_invoice_list / usp_sjo_invoice_get_by_code and by reports. Soft-deleted rows
-- (app_deleted_at set or "IsDeleted") are excluded. Column sources: see latam_v2/mapping/sjo.md.
--   id = "Id" (varchar 18), invoice_code = "Name", module_id = SJO application_master.app_id,
--   vendor_name / cuit from sjo_cuit (via "SJO_ID_Fiscal__c"), country_station = "SJO_Pais__c",
--   team_* = team_master row of the SJO app whose team_name (or team_code) equals "SJO_Team__c",
--   assigned_user_* = "SJO_Assign_To__c" (application_user.user_id as text), created_by = app_created_by,
--   updated_by / pdf_* / origin_* / destination_* / claim_number / filenet_id = NULL (no LATAM_V2 source),
--   is_manual = the row was created by the app ("Id" LIKE 'APP%').
-- =====================================================================
DROP VIEW IF EXISTS "LATAM_V2".vw_sjo_invoice_summary CASCADE;
CREATE VIEW "LATAM_V2".vw_sjo_invoice_summary AS
SELECT
    i."Id"::varchar(18)                                                         AS id,
    i."Name"::varchar(255)                                                      AS invoice_code,
    "LATAM_V2".ufn_module_slug(a.app_code)::varchar(100)                        AS module_slug,
    a.app_code::varchar(30)                                                     AS invoice_prefix,
    a.app_code::varchar(50)                                                     AS application_code,
    i."SJO_N_de_Factura__c"::varchar(30)                                        AS invoice_1a,
    NULL::varchar(30)                                                           AS invoice_2a,
    i."SJO_N_de_Factura__c"::varchar(50)                                        AS first_invoice_number,
    NULL::varchar(50)                                                           AS second_invoice_number,
    "LATAM_V2".ufn_sjo_as_date(i."SJO_Fecha_de_la_factura__c")                  AS invoice_date,
    substring(i."SJO_Expiry_Days__c" FROM '^\s*(\d{1,9})')::integer             AS expiry_days,
    coalesce("LATAM_V2".ufn_sjo_as_date(i."SJO_CUIT_Fecha_de_vencimiento_de_la_fact__c"),
             "LATAM_V2".ufn_sjo_as_date(i."SJO_Fecha_de_vencimiento_de_la_factura_F__c"))
        ::timestamp(0) with time zone                                           AS invoice_expiry_date,
    false                                                                       AS support_team,
    i."SJO_Settlement_Number__c"::text::varchar(255)                            AS pre_settlement_number,
    coalesce(upper(btrim(i."SJO_Tipo_de_documento__c")) = 'NC', false)          AS credit_note,
    i."SJO_Moneda_de_la_factura__c"::varchar(255)                               AS currency_code,
    coalesce(i."SJO_Total_de_la_factura__c", 0)::numeric(18,2)                  AS amount,
    i."SJO_Subtotal__c"::numeric(18,2)                                          AS invoice_subtotal,
    i."SJO_Total_de_la_factura__c"::numeric(18,2)                               AS invoice_subtotal_with_tax,
    i."SJO_Estado__c"::varchar(255)                                             AS status,
    coalesce("LATAM_V2".ufn_sjo_as_date(i."SJO_Fecha_de_recibido__c"),
             i."CreatedDate"::date, i.app_created_at::date)                     AS reception_date,
    (CASE WHEN i."SJO_Source__c" = 'Email' THEN i."CreatedDate" END)::timestamp(0) with time zone
                                                                                AS email_reception_date,
    c."SJO_Vendor_Name__c"::varchar(255)                                        AS vendor_name,
    c."Name"::varchar(255)                                                      AS cuit,
    i."SJO_Pais__c"::varchar(255)                                               AS country_station,
    NULL::uuid                                                                  AS pdf_attachment_id,
    NULL::varchar(255)                                                          AS pdf_file_name,
    NULL::varchar(255)                                                          AS pdf_title,
    NULL::varchar(100)                                                          AS pdf_mime_type,
    NULL::uuid                                                                  AS process_id,
    i."SJO_Subproceso__c"::varchar(255)                                         AS process_name,
    NULL::uuid                                                                  AS origin_city_id,
    NULL::varchar(255)                                                          AS origin_name,
    NULL::uuid                                                                  AS destination_city_id,
    NULL::varchar(255)                                                          AS destination_name,
    tm.team_id                                                                  AS team_id,
    coalesce(tm.team_name, i."SJO_Team__c")::varchar(255)                       AS team_name,
    "LATAM_V2".ufn_as_uuid(i."SJO_Assign_To__c")                                AS assigned_user_id,
    "LATAM_V2".ufn_user_name(i."SJO_Assign_To__c")                              AS assigned_user_name,
    NULL::numeric(18,2)                                                         AS claim_number,
    i."SJO_General_Comments__c"                                                 AS additional_info,
    NULL::varchar(255)                                                          AS filenet_id,
    "LATAM_V2".ufn_as_uuid(i.app_created_by)                                    AS created_by,
    "LATAM_V2".ufn_user_name(i.app_created_by)                                  AS created_by_name,
    NULL::uuid                                                                  AS updated_by,
    NULL::varchar(255)                                                          AS updated_by_name,
    (i."Id" LIKE 'APP%')                                                        AS is_manual,
    a.app_id                                                                    AS module_id
FROM "LATAM_V2".sjo_invoice i
JOIN "LATAM_V2".application_master a ON upper(a.app_code) = 'SJO' AND a.app_deleted_at IS NULL
LEFT JOIN "LATAM_V2".sjo_cuit c ON c."Id" = i."SJO_ID_Fiscal__c"
LEFT JOIN LATERAL (
    SELECT t.team_id, t.team_name
    FROM "LATAM_V2".team_master t
    WHERE t.app_id = a.app_id AND t.app_deleted_at IS NULL
      AND (lower(t.team_name) = lower(btrim(i."SJO_Team__c")) OR lower(t.team_code) = lower(btrim(i."SJO_Team__c")))
    ORDER BY (lower(t.team_name) = lower(btrim(i."SJO_Team__c"))) DESC, t.is_active DESC, t.team_code
    LIMIT 1
) tm ON true
WHERE i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false);
