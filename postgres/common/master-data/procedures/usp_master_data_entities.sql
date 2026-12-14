-- =====================================================================
-- latam_v3.usp_master_data_entities - the Configuration entities (tabs) in display order
-- Request:  none
-- Response: SETOF latam_v3.udt_master_data_entity_result
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_master_data_entities()
RETURNS SETOF latam_v3.udt_master_data_entity_result
LANGUAGE sql
STABLE
AS $$
    SELECT entity, label, parent_entity, code_required, has_color, sort_order
    FROM latam_v3.app_master_data_entities
    ORDER BY sort_order;
$$;
