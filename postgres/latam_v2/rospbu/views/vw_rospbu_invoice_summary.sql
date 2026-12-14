-- =====================================================================
-- "LATAM_V2".vw_rospbu_invoice_summary - one row per visible ROSPBU invoice ("LATAM_V2".rospbu_invoice),
-- with the SAME column names / order as the old rospbu.vw_invoice_summary (list, detail and reports read it).
-- id = "Id" (varchar 18), invoice_code = "Name", module_id = application_master.app_id of ROSPBU.
-- Vendor / CUIT from rospbu_cuit ("ROSPBU_ID_Fiscal__c"); team = team_master row of the ROSPBU app whose
-- team_name or team_code equals "ROSPBU_Team__c"; assigned user = "ROSPBU_Assign_To__c" (application_user id as text).
-- No LATAM_V2 source (always NULL): pdf_*, process_*, origin_*, destination_*, filenet_id, updated_by(_name);
-- claim_number is 0. Soft-deleted rows (app_deleted_at / "IsDeleted") are excluded.
-- Column sources: postgres/latam_v2/mapping/rospbu.md.
-- =====================================================================
DROP VIEW IF EXISTS "LATAM_V2".vw_rospbu_invoice_summary CASCADE;
CREATE VIEW "LATAM_V2".vw_rospbu_invoice_summary AS
SELECT
    i."Id"::varchar(18)                                                         AS id,
    i."Name"                                                                    AS invoice_code,
    "LATAM_V2".ufn_module_slug(a.app_code)                                      AS module_slug,
    upper(a.app_code)::varchar(30)                                              AS invoice_prefix,
    a.app_code                                                                  AS application_code,
    NULL::varchar(30)                                                           AS invoice_1a,
    NULL::varchar(30)                                                           AS invoice_2a,
    i."ROSPBU_N_de_Factura__c"::varchar(50)                                     AS first_invoice_number,
    NULL::varchar(50)                                                           AS second_invoice_number,
    coalesce("LATAM_V2".ufn_rospbu_text_date(i."ROSPBU_Fecha_de_la_factura__c"),
             "LATAM_V2".ufn_rospbu_text_date(i."Fecha_de_Fc__c"))               AS invoice_date,
    nullif(substring(i."ROSPBU_Expiry_Days__c" FROM '\d+'), '')::integer        AS expiry_days,
    coalesce("LATAM_V2".ufn_rospbu_text_date(i."ROSPB_Fecha_de_vencimiento_de_la_factura__c"),
             "LATAM_V2".ufn_rospbu_text_date(i."ROS_Fecha_de_vencimiento_de_la_factura_F__c"),
             "LATAM_V2".ufn_rospbu_text_date(i."Fecha_de_Vencimiento__c"))::timestamp(0) with time zone
                                                                                AS invoice_expiry_date,
    false                                                                       AS support_team,
    i."ROSPBU_Settlement_Number__c"::text::varchar(255)                         AS pre_settlement_number,
    coalesce(i."ROSPBU_Tipo_de_documento__c" ILIKE 'Nota de Cr%', false)        AS credit_note,
    coalesce(i."ROSPBU_Moneda_de_la_factura__c", i."Moneda_de_la_Fc__c")        AS currency_code,
    coalesce(i."ROSPBU_Total_de_la_factura__c", i."BMCRF_Inv_Total_de_la_FC__c",
             i."Total_de_la_FC__c", 0)::numeric(18,2)                           AS amount,
    i."ROSPBU_Subtotal__c"::numeric(18,2)                                       AS invoice_subtotal,
    i."ROSPBU_Total_de_la_factura__c"::numeric(18,2)                            AS invoice_subtotal_with_tax,
    i."ROSPBU_Estado__c"                                                        AS status,
    coalesce("LATAM_V2".ufn_rospbu_text_date(i."ROSPBU_Fecha_de_recibido__c"),
             i."CreatedDate"::date, i.app_created_at::date)                     AS reception_date,
    CASE WHEN i."ROSPBU_Source__c" = 'Email' THEN i."CreatedDate" END::timestamp(0) with time zone
                                                                                AS email_reception_date,
    c."ROSPBU_Vendor_Name__c"                                                   AS vendor_name,
    c."Name"                                                                    AS cuit,
    i."ROSPBU_Pais__c"                                                          AS country_station,
    NULL::uuid                                                                  AS pdf_attachment_id,
    NULL::varchar(255)                                                          AS pdf_file_name,
    NULL::varchar(255)                                                          AS pdf_title,
    NULL::varchar(100)                                                          AS pdf_mime_type,
    NULL::uuid                                                                  AS process_id,
    NULL::varchar(255)                                                          AS process_name,
    NULL::uuid                                                                  AS origin_city_id,
    NULL::varchar(255)                                                          AS origin_name,
    NULL::uuid                                                                  AS destination_city_id,
    NULL::varchar(255)                                                          AS destination_name,
    tm.team_id                                                                  AS team_id,
    coalesce(tm.team_name, i."ROSPBU_Team__c")                                  AS team_name,
    "LATAM_V2".ufn_as_uuid(i."ROSPBU_Assign_To__c")                             AS assigned_user_id,
    "LATAM_V2".ufn_user_name(i."ROSPBU_Assign_To__c")                           AS assigned_user_name,
    0::numeric(18,2)                                                            AS claim_number,
    i."BMCRF_Inv_Adicional_Info__c"::text                                       AS additional_info,
    NULL::varchar(255)                                                          AS filenet_id,
    "LATAM_V2".ufn_as_uuid(i.app_created_by)                                    AS created_by,
    "LATAM_V2".ufn_user_name(i.app_created_by)                                  AS created_by_name,
    NULL::uuid                                                                  AS updated_by,
    NULL::varchar(255)                                                          AS updated_by_name,
    (i."Id" LIKE 'APP%')                                                        AS is_manual,
    a.app_id                                                                    AS module_id
FROM "LATAM_V2".rospbu_invoice i
JOIN "LATAM_V2".application_master a ON upper(a.app_code) = 'ROSPBU'
LEFT JOIN "LATAM_V2".rospbu_cuit c ON c."Id" = i."ROSPBU_ID_Fiscal__c"
LEFT JOIN LATERAL (
    SELECT t.team_id, t.team_name
    FROM "LATAM_V2".team_master t
    WHERE t.app_id = a.app_id AND t.app_deleted_at IS NULL
      AND (t.team_name = i."ROSPBU_Team__c" OR t.team_code = i."ROSPBU_Team__c")
    ORDER BY (t.team_name = i."ROSPBU_Team__c") DESC, t.is_active DESC, t.team_code
    LIMIT 1
) tm ON true
WHERE i.app_deleted_at IS NULL
  AND NOT coalesce(i."IsDeleted", false);
