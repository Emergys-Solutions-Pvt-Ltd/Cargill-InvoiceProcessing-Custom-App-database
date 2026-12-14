-- =====================================================================
-- "LATAM_V2".ufn_master_data_entity_defs - the Settings > Configuration lists over LATAM_V2 tables
-- (replaces the old table app.master_data_entities):
--   countries      -> country_master          (code required)
--   business-units -> business_unit_master    (code required)
--   erp-systems    -> erp_master              (code required)
--   currencies     -> currency_master         (code required; new list)
--   teams          -> team_master             (per app: parent = application; code made from the name when empty)
--   statuses       -> picklist_value_master of each app's invoice status picklist (parent = application;
--                     only values added by an admin (admin_added_flag) can be changed)
--   applications   -> application_master      (read-only; parent list of teams / statuses; not shown as a list)
-- states, cities, processes have no LATAM_V2 table and are not offered. No list has a colour any more.
-- Request:  (none)
-- Response: SETOF "LATAM_V2".udt_master_data_entity_result (applications has sort_order 0)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_master_data_entity_defs()
RETURNS SETOF "LATAM_V2".udt_master_data_entity_result
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT e.entity::varchar(40), e.label::varchar(60), e.parent_entity::varchar(40), e.code_required, e.has_color, e.sort_order
    FROM (VALUES
        ('applications',   'Application',   NULL,           true,  false, 0),
        ('countries',      'Country',       NULL,           true,  false, 10),
        ('business-units', 'Business unit', NULL,           true,  false, 40),
        ('teams',          'Team',          'applications', false, false, 50),
        ('statuses',       'Status',        'applications', true,  false, 60),
        ('erp-systems',    'ERP system',    NULL,           true,  false, 80),
        ('currencies',     'Currency',      NULL,           true,  false, 90)
    ) AS e(entity, label, parent_entity, code_required, has_color, sort_order);
$$;
