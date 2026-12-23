-- =====================================================================
-- latam.usp_lookup_get_all - dropdown sources for the Create / Bulk invoice modals and filters
-- Request:  none
-- Response: latam.udt_lookups_result - vendors = latam.udt_vendor_result[] (active, by name),
--           stations / teams = latam.udt_lookup_value_result[],
--           statuses = latam.udt_master_data_option_result[] (active, in workflow order)
-- =====================================================================
-- latam: p_app (application code or db schema: GP / gpp, sjo, rospbu) = vendors of that app only; NULL = all apps
-- (user decisions 2026-12-22: vendors per app; GP vendors = ros_cuit).
CREATE OR REPLACE FUNCTION latam.usp_lookup_get_all(p_app text DEFAULT NULL)
RETURNS latam.udt_lookups_result
LANGUAGE sql
STABLE
AS $$
    SELECT
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(v.id, v.legal_name, v.cuit)::latam.udt_vendor_result) ORDER BY v.legal_name)
                  FROM (SELECT * FROM latam.vw_gpp_vendors WHERE p_app IS NULL OR lower(p_app) IN ('gp', 'gpp')
                        UNION ALL
                        SELECT * FROM latam.vw_sjo_vendors WHERE p_app IS NULL OR lower(p_app) = 'sjo'
                        UNION ALL
                        SELECT * FROM latam.vw_rospbu_vendors WHERE p_app IS NULL OR lower(p_app) = 'rospbu') v
                  WHERE v.is_active), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(s.display_name, s.rn)::latam.udt_lookup_value_result) ORDER BY s.rn)
                  FROM (SELECT display_name, (row_number() OVER (ORDER BY display_name))::integer AS rn
                        FROM latam.app_country_stations) s), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(t) ORDER BY t.sort_order) FROM latam.usp_team_list() t), '[]'::jsonb),
        coalesce((SELECT jsonb_agg(to_jsonb(ROW(s.id, s.code, s.name, NULL, s.color)::latam.udt_master_data_option_result)
                                   ORDER BY s.sort_order, s.id)
                  FROM latam.app_statuses s WHERE s.is_active), '[]'::jsonb);
$$;
