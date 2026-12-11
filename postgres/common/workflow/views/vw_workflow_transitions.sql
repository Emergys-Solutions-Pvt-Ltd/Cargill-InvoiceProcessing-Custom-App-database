-- =====================================================================
-- app.vw_workflow_transitions - transitions with display codes / names. The first columns match
-- app.udt_workflow_transition_result in order; application_id is a filter column.
-- Used by: app.usp_workflow_transition_list, app.usp_workflow_transition_save
-- =====================================================================
CREATE OR REPLACE VIEW app.vw_workflow_transitions AS
SELECT
    t.id, t.actor_role_id, r.code AS actor_role_code, t.from_state_id, fs.status_code AS from_status,
    t.process_id, p.name AS process_name, t.path, t.country_id, t.owner_team_id, ot.name AS owner_team_name,
    t.action_kind, t.to_state_id, ts.status_code AS to_status, t.to_stage_id, sg.status_code AS to_stage,
    t.guard_codes, t.next_owner_team_id, nt.name AS next_owner_team_name, t.requires_assignee_role_id,
    t.clears_assignee_role_ids, t.set_flags, t.sort_order, t.source_ref, t.notes, t.is_active,
    t.application_id, t.reopens_closed
FROM app.workflow_transitions t
JOIN app.workflow_roles r       ON r.id = t.actor_role_id
JOIN app.workflow_states ts     ON ts.id = t.to_state_id
LEFT JOIN app.workflow_states fs ON fs.id = t.from_state_id
LEFT JOIN app.workflow_states sg ON sg.id = t.to_stage_id
LEFT JOIN app.processes p       ON p.id = t.process_id
LEFT JOIN app.teams ot          ON ot.id = t.owner_team_id
LEFT JOIN app.teams nt          ON nt.id = t.next_owner_team_id;
