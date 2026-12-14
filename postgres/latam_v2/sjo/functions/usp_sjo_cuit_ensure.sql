-- =====================================================================
-- "LATAM_V2".usp_sjo_cuit_ensure - the sjo_cuit."Id" (vendor / ID Fiscal record) for an ID Fiscal, creating the
-- sjo_cuit row when none exists. Internal helper of usp_sjo_invoice_create_batch / usp_sjo_invoice_sjo_fields_save
-- (sjo_invoice."SJO_ID_Fiscal__c" is a FK to sjo_cuit."Id"; the fiscal number itself is sjo_cuit."Name").
-- Existing rows are matched on "Name" (trimmed, case-insensitive), preferring the same country, then BU; they
-- are never modified. A new row gets "Id" = ufn_new_record_id(), "Name" = ID Fiscal, vendor name, A.B. number /
-- name, country, BU and "SJO_is_New_Cuit__c" = true.
-- Request:  p_id_fiscal (required), p_vendor_name, p_ab_number, p_ab_name, p_country, p_business_unit
-- Response: varchar(18) sjo_cuit."Id"
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_cuit_ensure(
    p_id_fiscal      text,
    p_vendor_name    text DEFAULT NULL,
    p_ab_number      text DEFAULT NULL,
    p_ab_name        text DEFAULT NULL,
    p_country        text DEFAULT NULL,
    p_business_unit  text DEFAULT NULL
)
RETURNS varchar(18)
LANGUAGE plpgsql
AS $$
DECLARE
    v_fiscal  text := nullif(btrim(p_id_fiscal), '');
    v_id      varchar(18);
    v_actor   uuid := "LATAM_V2".ufn_current_user_id();
BEGIN
    IF v_fiscal IS NULL THEN
        RAISE EXCEPTION 'ID Fiscal is required.' USING ERRCODE = 'CA400';
    END IF;

    SELECT c."Id" INTO v_id
    FROM "LATAM_V2".sjo_cuit c
    WHERE lower(btrim(c."Name")) = lower(v_fiscal)
      AND c.app_deleted_at IS NULL AND NOT coalesce(c."IsDeleted", false)
    ORDER BY (lower(c."SJO_Pais__c") = lower(btrim(p_country))) DESC NULLS LAST,
             (lower(c."SJO_BU__c") = lower(btrim(p_business_unit))) DESC NULLS LAST,
             (c."Id" LIKE 'APP%'), c."Id"
    LIMIT 1;
    IF v_id IS NOT NULL THEN
        RETURN v_id;
    END IF;

    v_id := "LATAM_V2".ufn_new_record_id();
    INSERT INTO "LATAM_V2".sjo_cuit
        ("Id", "IsDeleted", "Name", "CreatedDate", "LastModifiedDate",
         "SJO_Vendor_Name__c", "SJO_AB_Number__c", "SJO_AB_Name__c", "SJO_Pais__c", "SJO_BU__c", "SJO_is_New_Cuit__c",
         app_created_by, app_created_at)
    VALUES
        (v_id, false, v_fiscal, now(), now(),
         nullif(btrim(p_vendor_name), ''), nullif(btrim(p_ab_number), ''), nullif(btrim(p_ab_name), ''),
         nullif(btrim(p_country), ''), nullif(btrim(p_business_unit), ''), true,
         coalesce(v_actor::text, current_user), now());
    RETURN v_id;
END;
$$;
