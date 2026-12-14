-- =====================================================================
-- "LATAM_V2".usp_master_data_entities - the Settings > Configuration lists (port of app.usp_master_data_entities)
-- Now: countries, business-units, teams, statuses, erp-systems, currencies (states, cities, processes have no
-- LATAM_V2 table). 'applications' is not listed (parent list only; see ufn_master_data_entity_defs).
-- Response: SETOF "LATAM_V2".udt_master_data_entity_result ordered by sort_order
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_master_data_entities()
RETURNS SETOF "LATAM_V2".udt_master_data_entity_result
LANGUAGE sql
STABLE
AS $$
    SELECT * FROM "LATAM_V2".ufn_master_data_entity_defs() e WHERE e.entity <> 'applications' ORDER BY e.sort_order;
$$;
