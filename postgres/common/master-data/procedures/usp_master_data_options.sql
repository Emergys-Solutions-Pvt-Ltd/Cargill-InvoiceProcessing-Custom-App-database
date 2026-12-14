-- =====================================================================
-- latam_v3.usp_master_data_options - active items of one entity for dropdowns
-- Request:  p_entity, p_parent_id (optional filter, e.g. states of one country)
-- Response: SETOF latam_v3.udt_master_data_option_result, ordered by sort_order then name
-- Errors:   CA404 unknown entity
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_master_data_options(p_entity text, p_parent_id uuid DEFAULT NULL)
RETURNS SETOF latam_v3.udt_master_data_option_result
LANGUAGE plpgsql
STABLE
AS $$
BEGIN
    RETURN QUERY EXECUTE
        'SELECT b.id, b.code, b.name, b.parent_id, b.color
         FROM (' || latam_v3.ufn_master_data_select_sql(p_entity) || ') b
         WHERE b.is_active AND ($1::uuid IS NULL OR b.parent_id = $1)
         ORDER BY b.sort_order, lower(b.name), b.id'
    USING p_parent_id;
END;
$$;
