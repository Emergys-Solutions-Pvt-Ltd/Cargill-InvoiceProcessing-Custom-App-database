-- =====================================================================
-- "LATAM_V2".ufn_sjo_invoice_fields - the SJO fields of one invoice as jsonb of
-- "LATAM_V2".udt_sjo_invoice_fields_result (port of sjo.ufn_invoice_sjo_fields).
-- Country / BU / ERP: sjo_invoice stores the picklist TEXT ("SJO_Pais__c", "SJO_BU__c", "SJO_ERP__c");
-- it is resolved to country_master / business_unit_master / erp_master by code, then by name. When there is no
-- match the id is NULL and code / name repeat the stored text (the old function returned NULL instead).
-- id_fiscal = sjo_cuit."Name" of "SJO_ID_Fiscal__c"; ab_number / ab_name = the invoice's A.B. columns, else the
-- CUIT's; critical_vendor = "SJO_Urgente__c"; urgent_invoice = "SJO_Urgent_Invoice__c";
-- flow_turn_down = "SJO_Flow_Turn_check__c"; updated_at = "LastModifiedDate".
-- Request:  p_invoice_id = sjo_invoice."Id" (was uuid)
-- Response: jsonb | NULL when the invoice does not exist / is deleted
-- =====================================================================
DROP FUNCTION IF EXISTS "LATAM_V2".ufn_sjo_invoice_fields(varchar);
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_sjo_invoice_fields(p_invoice_id varchar)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
    SELECT to_jsonb(ROW(
               co.country_id,
               coalesce(co.country_code, i."SJO_Pais__c"), coalesce(co.country_name, i."SJO_Pais__c"),
               bu.business_unit_id,
               coalesce(bu.business_unit_code, i."SJO_BU__c"), coalesce(bu.business_unit_name, i."SJO_BU__c"),
               er.erp_id,
               coalesce(er.erp_code, i."SJO_ERP__c"), coalesce(er.erp_name, i."SJO_ERP__c"),
               coalesce(cu."Name", i."SJO_ID_Fiscal__c"),
               coalesce(nullif(btrim(i."SJO_A_B_Number__c"), ''), nullif(btrim(i."SJO_CUIT_AB_Number__c"), ''), cu."SJO_AB_Number__c"),
               coalesce(nullif(btrim(i."SJO_A_B_Name__c"), ''), nullif(btrim(i."SJO_CUIT_AB_Name__c"), ''), cu."SJO_AB_Name__c"),
               coalesce(i."SJO_Flow_Turn_check__c", false),
               coalesce(i."SJO_Urgente__c", false),
               coalesce(i."SJO_Urgent_Invoice__c", false),
               coalesce(i."LastModifiedDate", i."CreatedDate", i.app_created_at)
           )::"LATAM_V2".udt_sjo_invoice_fields_result)
    FROM "LATAM_V2".sjo_invoice i
    LEFT JOIN "LATAM_V2".sjo_cuit cu ON cu."Id" = i."SJO_ID_Fiscal__c"
    LEFT JOIN LATERAL (
        SELECT c.country_id, c.country_code, c.country_name FROM "LATAM_V2".country_master c
        WHERE c.app_deleted_at IS NULL
          AND (lower(c.country_code) = lower(btrim(i."SJO_Pais__c")) OR lower(c.country_name) = lower(btrim(i."SJO_Pais__c")))
        ORDER BY (lower(c.country_code) = lower(btrim(i."SJO_Pais__c"))) DESC, c.is_active DESC LIMIT 1
    ) co ON true
    LEFT JOIN LATERAL (
        SELECT b.business_unit_id, b.business_unit_code, b.business_unit_name FROM "LATAM_V2".business_unit_master b
        WHERE b.app_deleted_at IS NULL
          AND (lower(b.business_unit_code) = lower(btrim(i."SJO_BU__c")) OR lower(b.business_unit_name) = lower(btrim(i."SJO_BU__c")))
        ORDER BY (lower(b.business_unit_code) = lower(btrim(i."SJO_BU__c"))) DESC, b.is_active DESC LIMIT 1
    ) bu ON true
    LEFT JOIN LATERAL (
        SELECT e.erp_id, e.erp_code, e.erp_name FROM "LATAM_V2".erp_master e
        WHERE e.app_deleted_at IS NULL
          AND (lower(e.erp_code) = lower(btrim(i."SJO_ERP__c")) OR lower(e.erp_name) = lower(btrim(i."SJO_ERP__c")))
        ORDER BY (lower(e.erp_code) = lower(btrim(i."SJO_ERP__c"))) DESC, e.is_active DESC LIMIT 1
    ) er ON true
    WHERE i."Id" = p_invoice_id AND i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false);
$$;
