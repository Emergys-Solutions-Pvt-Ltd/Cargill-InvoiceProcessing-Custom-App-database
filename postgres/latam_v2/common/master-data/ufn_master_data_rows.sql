-- =====================================================================
-- "LATAM_V2".ufn_master_data_rows - every non-deleted item of one Configuration list in the
-- udt_master_data_result shape (replaces app.ufn_master_data_select_sql).
--   description = NULL and updated_at = NULL (no such columns in LATAM_V2 masters);
--   sort_order  = 0, except statuses (= picklist display_order); color = NULL.
--   teams / statuses: parent_id = app_id, parent_name = app_name.
-- Request:  p_entity
-- Response: SETOF "LATAM_V2".udt_master_data_result
-- Errors:   CA404 unknown list
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_master_data_rows(p_entity text)
RETURNS SETOF "LATAM_V2".udt_master_data_result
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    CASE p_entity
    WHEN 'applications' THEN
        RETURN QUERY SELECT a.app_id, a.app_code::varchar(255), a.app_name::varchar(255), NULL::varchar(500),
                            NULL::uuid, NULL::varchar(255), NULL::varchar(20), 0, a.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".application_master a WHERE a.app_deleted_at IS NULL;
    WHEN 'countries' THEN
        RETURN QUERY SELECT c.country_id, c.country_code::varchar(255), c.country_name::varchar(255), NULL::varchar(500),
                            NULL::uuid, NULL::varchar(255), NULL::varchar(20), 0, c.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".country_master c WHERE c.app_deleted_at IS NULL;
    WHEN 'business-units' THEN
        RETURN QUERY SELECT b.business_unit_id, b.business_unit_code::varchar(255), b.business_unit_name::varchar(255),
                            NULL::varchar(500), NULL::uuid, NULL::varchar(255), NULL::varchar(20), 0, b.is_active,
                            NULL::timestamptz(0)
                     FROM "LATAM_V2".business_unit_master b WHERE b.app_deleted_at IS NULL;
    WHEN 'erp-systems' THEN
        RETURN QUERY SELECT e.erp_id, e.erp_code::varchar(255), e.erp_name::varchar(255), NULL::varchar(500),
                            NULL::uuid, NULL::varchar(255), NULL::varchar(20), 0, e.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".erp_master e WHERE e.app_deleted_at IS NULL;
    WHEN 'currencies' THEN
        RETURN QUERY SELECT c.currency_id, c.currency_code::varchar(255), c.currency_name::varchar(255), NULL::varchar(500),
                            NULL::uuid, NULL::varchar(255), NULL::varchar(20), 0, c.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".currency_master c WHERE c.app_deleted_at IS NULL;
    WHEN 'teams' THEN
        RETURN QUERY SELECT t.team_id, t.team_code::varchar(255), t.team_name::varchar(255), NULL::varchar(500),
                            a.app_id, a.app_name::varchar(255), NULL::varchar(20), 0, t.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".team_master t
                     JOIN "LATAM_V2".application_master a ON a.app_id = t.app_id
                     WHERE t.app_deleted_at IS NULL;
    WHEN 'statuses' THEN
        RETURN QUERY SELECT v.picklist_value_id, v.value_code::varchar(255), v.value_label::varchar(255), NULL::varchar(500),
                            a.app_id, a.app_name::varchar(255), NULL::varchar(20), coalesce(v.display_order, 0),
                            v.is_active, NULL::timestamptz(0)
                     FROM "LATAM_V2".application_master a
                     JOIN "LATAM_V2".picklist_value_master v
                       ON v.picklist_id = "LATAM_V2".ufn_invoice_picklist_id(a.app_id, "LATAM_V2".ufn_status_field(a.app_code))
                     WHERE a.app_deleted_at IS NULL AND v.app_deleted_at IS NULL;
    ELSE
        RAISE EXCEPTION 'Unknown configuration list ''%''', p_entity USING ERRCODE = 'CA404';
    END CASE;
END;
$$;
