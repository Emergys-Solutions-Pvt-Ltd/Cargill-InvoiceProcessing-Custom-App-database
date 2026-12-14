-- =====================================================================
-- "LATAM_V2".usp_lookup_get_all - every dropdown source of the invoice screens (port of app.usp_lookup_get_all)
-- The old function had no parameter (one global list each); the sources are per app now, so a new optional
-- p_module_id selects the app (NULL = GP). The backend should pass the module of the screen.
--   vendors  : the app's CUIT table (GP and ROSPBU: rospbu_cuit, SJO: sjo_cuit), non-deleted rows;
--              { id: "Id" (varchar 18), legal_name: <BU>_Vendor_Name__c, cuit: "Name" (CUIT ID) } by legal_name
--   stations : GP picklist BMCRF_Country_Station__c (GP-Invoice) for every app; { name, sort_order } by name
--   teams    : the app's active team_master rows; { name, sort_order } by team_code
--   statuses : the app's invoice status picklist values (GP BMCRF_Status__c, SJO SJO_Estado__c,
--              ROSPBU ROSPBU_Estado__c); { id: picklist_value_id, code: value_code, name: value_label,
--              parent_id: NULL, color: NULL } in display_order
-- Request:  p_module_id (application_master.app_id; NULL = GP)
-- Response: "LATAM_V2".udt_lookups_result
-- Errors:   CA404 unknown module
-- =====================================================================
DROP FUNCTION IF EXISTS "LATAM_V2".usp_lookup_get_all();
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_lookup_get_all(p_module_id uuid DEFAULT NULL)
RETURNS "LATAM_V2".udt_lookups_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app_id   uuid := coalesce(p_module_id, "LATAM_V2".ufn_app_id('GP'));
    v_app_code text;
    v_gp_id    uuid := "LATAM_V2".ufn_app_id('GP');
    v_result   "LATAM_V2".udt_lookups_result;
BEGIN
    SELECT upper(app_code) INTO v_app_code FROM "LATAM_V2".application_master
    WHERE app_id = v_app_id AND app_deleted_at IS NULL;
    IF v_app_code IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    IF v_app_code = 'SJO' THEN
        SELECT coalesce(jsonb_agg(to_jsonb(ROW(c."Id", c."SJO_Vendor_Name__c", c."Name")::"LATAM_V2".udt_vendor_result)
                                  ORDER BY c."SJO_Vendor_Name__c", c."Name"), '[]'::jsonb)
        INTO v_result.vendors
        FROM "LATAM_V2".sjo_cuit c
        WHERE NOT coalesce(c."IsDeleted", false) AND c.app_deleted_at IS NULL;
    ELSE
        SELECT coalesce(jsonb_agg(to_jsonb(ROW(c."Id", c."ROSPBU_Vendor_Name__c", c."Name")::"LATAM_V2".udt_vendor_result)
                                  ORDER BY c."ROSPBU_Vendor_Name__c", c."Name"), '[]'::jsonb)
        INTO v_result.vendors
        FROM "LATAM_V2".rospbu_cuit c
        WHERE NOT coalesce(c."IsDeleted", false) AND c.app_deleted_at IS NULL;
    END IF;

    SELECT coalesce(jsonb_agg(to_jsonb(ROW(s.value_label, s.rn)::"LATAM_V2".udt_lookup_value_result) ORDER BY s.rn), '[]'::jsonb)
    INTO v_result.stations
    FROM (SELECT v.value_label, (row_number() OVER (ORDER BY v.value_label))::integer AS rn
          FROM "LATAM_V2".picklist_value_master v
          WHERE v.picklist_id = "LATAM_V2".ufn_invoice_picklist_id(v_gp_id, 'BMCRF_Country_Station__c')
            AND v.is_active AND v.app_deleted_at IS NULL) s;

    SELECT coalesce(jsonb_agg(to_jsonb(t) ORDER BY t.sort_order), '[]'::jsonb)
    INTO v_result.teams
    FROM "LATAM_V2".usp_team_list(v_app_id) t;

    SELECT coalesce(jsonb_agg(to_jsonb(ROW(v.picklist_value_id, v.value_code, v.value_label, NULL, NULL)
                                       ::"LATAM_V2".udt_master_data_option_result)
                              ORDER BY v.display_order NULLS LAST, v.value_label), '[]'::jsonb)
    INTO v_result.statuses
    FROM "LATAM_V2".picklist_value_master v
    WHERE v.picklist_id = "LATAM_V2".ufn_invoice_picklist_id(v_app_id, "LATAM_V2".ufn_status_field(v_app_code))
      AND v.is_active AND v.app_deleted_at IS NULL;

    RETURN v_result;
END;
$$;
