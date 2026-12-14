-- =====================================================================
-- "LATAM_V2".usp_sjo_invoice_sjo_fields_save - Invoice Details "Save" of the SJO fields (port of
-- sjo.usp_invoice_sjo_fields_save).
-- The ids are country_master.country_id, business_unit_master.business_unit_id and erp_master.erp_id (active);
-- sjo_invoice stores their CODES in "SJO_Pais__c", "SJO_BU__c", "SJO_ERP__c" (Salesforce picklist text).
-- ID Fiscal -> "SJO_ID_Fiscal__c" = sjo_cuit."Id" of that fiscal number (created when missing,
-- usp_sjo_cuit_ensure); A.B. Number -> "SJO_A_B_Number__c"; A.B. Name -> "SJO_A_B_Name__c";
-- flow turn down -> "SJO_Flow_Turn_check__c"; critical vendor -> "SJO_Urgente__c";
-- urgent invoice -> "SJO_Urgent_Invoice__c"; "LastModifiedDate" = now(). p_updated_by is not stored (no column).
-- Request:  p_invoice_code, p_updated_by, p_country_id, p_business_unit_id, p_erp_system_id, p_id_fiscal,
--           p_ab_number, p_ab_name, p_flow_turn_down, p_critical_vendor, p_urgent_invoice
-- Response: "LATAM_V2".udt_row_count_result
-- Errors:   CA404 invoice not found, CA400 missing / inactive value or too long
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_invoice_sjo_fields_save(
    p_invoice_code      text,
    p_updated_by        uuid,
    p_country_id        uuid,
    p_business_unit_id  uuid,
    p_erp_system_id     uuid,
    p_id_fiscal         text,
    p_ab_number         text    DEFAULT NULL,
    p_ab_name           text    DEFAULT NULL,
    p_flow_turn_down    boolean DEFAULT false,
    p_critical_vendor   boolean DEFAULT false,
    p_urgent_invoice    boolean DEFAULT false
)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id   varchar(18);
    v_vendor_name  text;
    v_country      text;
    v_bu           text;
    v_erp          text;
    v_cuit_id      varchar(18);
    v_rows         integer;
BEGIN
    SELECT i."Id", c."SJO_Vendor_Name__c" INTO v_invoice_id, v_vendor_name
    FROM "LATAM_V2".sjo_invoice i
    LEFT JOIN "LATAM_V2".sjo_cuit c ON c."Id" = i."SJO_ID_Fiscal__c"
    WHERE i."Name" = p_invoice_code AND i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false)
    ORDER BY i."Id" LIMIT 1;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    IF p_country_id IS NULL OR p_business_unit_id IS NULL OR p_erp_system_id IS NULL
       OR nullif(btrim(p_id_fiscal), '') IS NULL THEN
        RAISE EXCEPTION 'Country, BU, ERP and ID Fiscal are required.' USING ERRCODE = 'CA400';
    END IF;
    SELECT country_code INTO v_country FROM "LATAM_V2".country_master
    WHERE country_id = p_country_id AND is_active AND app_deleted_at IS NULL;
    IF v_country IS NULL THEN
        RAISE EXCEPTION 'Selected country does not exist or is inactive.' USING ERRCODE = 'CA400';
    END IF;
    SELECT business_unit_code INTO v_bu FROM "LATAM_V2".business_unit_master
    WHERE business_unit_id = p_business_unit_id AND is_active AND app_deleted_at IS NULL;
    IF v_bu IS NULL THEN
        RAISE EXCEPTION 'Selected BU does not exist or is inactive.' USING ERRCODE = 'CA400';
    END IF;
    SELECT erp_code INTO v_erp FROM "LATAM_V2".erp_master
    WHERE erp_id = p_erp_system_id AND is_active AND app_deleted_at IS NULL;
    IF v_erp IS NULL THEN
        RAISE EXCEPTION 'Selected ERP does not exist or is inactive.' USING ERRCODE = 'CA400';
    END IF;
    IF char_length(btrim(p_id_fiscal)) > 30 OR char_length(btrim(p_ab_number)) > 30 OR char_length(btrim(p_ab_name)) > 255 THEN
        RAISE EXCEPTION 'ID Fiscal / A.B. Number (max 30) or A.B. Name (max 255) is too long.' USING ERRCODE = 'CA400';
    END IF;

    v_cuit_id := "LATAM_V2".usp_sjo_cuit_ensure(p_id_fiscal, NULL, p_ab_number, p_ab_name, v_country, v_bu);

    UPDATE "LATAM_V2".sjo_invoice SET
        "SJO_Pais__c"            = v_country,
        "SJO_BU__c"              = v_bu,
        "SJO_ERP__c"             = v_erp,
        "SJO_ID_Fiscal__c"       = v_cuit_id,
        "SJO_A_B_Number__c"      = nullif(btrim(p_ab_number), ''),
        "SJO_A_B_Name__c"        = nullif(btrim(p_ab_name), ''),
        "SJO_Flow_Turn_check__c" = coalesce(p_flow_turn_down, false),
        "SJO_Urgente__c"         = coalesce(p_critical_vendor, false),
        "SJO_Urgent_Invoice__c"  = coalesce(p_urgent_invoice, false),
        "LastModifiedDate"       = now()
    WHERE "Id" = v_invoice_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    RETURN ROW(v_rows)::"LATAM_V2".udt_row_count_result;
END;
$$;
