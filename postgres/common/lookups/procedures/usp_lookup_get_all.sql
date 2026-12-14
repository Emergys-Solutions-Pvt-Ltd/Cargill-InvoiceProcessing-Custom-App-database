-- =====================================================================
-- latam_v3.usp_lookup_get_all - dropdown sources for the Create / Bulk invoice modals and filters
-- Request:  none
-- Response: latam_v3.udt_lookups_result - vendors = latam_v3.udt_vendor_result[] (active, by name),
--           stations / teams = latam_v3.udt_lookup_value_result[],
--           statuses = latam_v3.udt_master_data_option_result[] (active, in workflow order)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_lookup_get_all()
RETURNS latam_v3.udt_lookups_result
LANGUAGE sql
STABLE
AS $$
    SELECT
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(v.id, v.legal_name, v.cuit)::latam_v3.udt_vendor_result) ORDER BY v.legal_name)
                  FROM latam_v3.app_vendors v WHERE v.is_active), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(s.display_name, s.rn)::latam_v3.udt_lookup_value_result) ORDER BY s.rn)
                  FROM (SELECT display_name, (row_number() OVER (ORDER BY display_name))::integer AS rn
                        FROM latam_v3.app_country_stations) s), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY t.sort_order) FROM latam_v3.usp_team_list() t), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(s.id, s.code, s.name, NULL, s.color)::latam_v3.udt_master_data_option_result)
                                   ORDER BY s.sort_order, s.id)
                  FROM latam_v3.app_statuses s WHERE s.is_active), '[]'::jsonb);
$$;
