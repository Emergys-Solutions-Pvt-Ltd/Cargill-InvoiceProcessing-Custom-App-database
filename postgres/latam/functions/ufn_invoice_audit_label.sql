-- =====================================================================
-- latam.ufn_invoice_audit_label - display text of an invoice column value for the audit history
-- Reference columns (ids) become the referenced name; other values are returned unchanged.
-- An id that no longer resolves (or is not a uuid) is returned as is.
-- Used by: latam.ufn_invoice_audit_trigger
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_invoice_audit_label(p_field text, p_value text)
RETURNS text
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_id    uuid;
    v_label text;
BEGIN
    IF p_field ~ '^of_approver_[0-9]+_id$' THEN
        p_field := 'of_approver_id';          -- ROSPBU OF Approver 1..10 (H-PO-PD-010)
    END IF;
    IF p_value IS NULL
       OR p_field NOT IN ('process_id', 'origin_city_id', 'destination_city_id', 'team_id', 'assigned_user_id',
                          'vendor_id', 'station_id', 'module_id', 'country_id', 'business_unit_id', 'erp_system_id',
                          'coding_user_id', 'bu_user_id', 'user_id', 'approver_id', 'of_approver_id')
       OR p_value !~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RETURN p_value;
    END IF;
    v_id := p_value::uuid;

    CASE p_field
        WHEN 'process_id'          THEN SELECT name INTO v_label FROM latam.app_processes WHERE id = v_id;
        WHEN 'origin_city_id'      THEN SELECT name INTO v_label FROM latam.app_cities WHERE id = v_id;
        WHEN 'destination_city_id' THEN SELECT name INTO v_label FROM latam.app_cities WHERE id = v_id;
        WHEN 'team_id'             THEN SELECT name INTO v_label FROM latam.app_teams WHERE id = v_id;
        WHEN 'assigned_user_id'    THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'coding_user_id'      THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'bu_user_id'          THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'user_id'             THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'approver_id'         THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'of_approver_id'      THEN SELECT name INTO v_label FROM latam.app_auth_users WHERE id = v_id;
        WHEN 'vendor_id'           THEN SELECT v.legal_name INTO v_label FROM (SELECT id, legal_name FROM latam.vw_gpp_vendors UNION ALL SELECT id, legal_name FROM latam.vw_sjo_vendors UNION ALL SELECT id, legal_name FROM latam.vw_rospbu_vendors) v WHERE v.id = v_id;
        WHEN 'station_id'          THEN SELECT display_name INTO v_label FROM latam.app_country_stations WHERE id = v_id;
        WHEN 'module_id'           THEN SELECT name INTO v_label FROM latam.app_modules WHERE id = v_id;
        WHEN 'country_id'          THEN SELECT name INTO v_label FROM latam.app_countries WHERE id = v_id;
        WHEN 'business_unit_id'    THEN SELECT name INTO v_label FROM latam.app_business_units WHERE id = v_id;
        WHEN 'erp_system_id'       THEN SELECT name INTO v_label FROM latam.sjo_erp_systems WHERE id = v_id;
    END CASE;

    RETURN coalesce(v_label, p_value);
END;
$$;
