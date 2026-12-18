-- =====================================================================
-- latam.vw_field_access_rules - field access rules with role / status codes. The first columns match
-- latam.udt_field_access_rule_result in order; application_id is a filter column.
-- Used by: latam.usp_field_access_rule_list, latam.usp_field_access_rule_save
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_field_access_rules AS
SELECT f.id, f.screen, f.field_key, f.role_id, r.code AS role_code, f.state_id, s.status_code,
       f.access, f.source_ref, f.is_active, f.condition, f.source, f.source_note, f.is_provisional,
       f.application_id
FROM latam.app_field_access_rules f
LEFT JOIN latam.app_workflow_roles r  ON r.id = f.role_id
LEFT JOIN latam.app_workflow_states s ON s.id = f.state_id;
