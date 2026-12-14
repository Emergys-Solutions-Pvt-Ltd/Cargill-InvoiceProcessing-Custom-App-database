-- =====================================================================
-- "LATAM_V2".usp_master_data_options - active items of a list for dropdowns (port of app.usp_master_data_options)
-- Also answers p_entity = 'applications' (parent dropdown of teams / statuses).
-- Request:  p_entity, p_parent_id (teams / statuses: application app_id)
-- Response: SETOF "LATAM_V2".udt_master_data_option_result ordered by sort_order, name
-- Errors:   CA404 unknown list
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_master_data_options(p_entity text, p_parent_id uuid DEFAULT NULL)
RETURNS SETOF "LATAM_V2".udt_master_data_option_result
LANGUAGE sql
STABLE
AS $$
    SELECT b.id, b.code, b.name, b.parent_id, b.color
    FROM "LATAM_V2".ufn_master_data_rows(p_entity) b
    WHERE b.is_active AND (p_parent_id IS NULL OR b.parent_id = p_parent_id)
    ORDER BY b.sort_order, lower(b.parent_name), lower(b.name), b.id;
$$;
