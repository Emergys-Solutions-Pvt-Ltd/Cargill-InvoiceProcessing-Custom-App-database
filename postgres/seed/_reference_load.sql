-- =====================================================================
-- Workflow reference data: load pg_temp.wf_ref into latam_v3.app_workflow_transitions for application :'wf_app'
-- Insert-only: a rule that already exists (same natural key) is left as it is, so admin edits and
-- deactivations survive re-deploys. Unknown codes / names stop the deploy (typo guard).
-- Skipped entirely when the application does not exist yet (fresh database before seed: run the deploy again).
-- =====================================================================
SET wf.app = :'wf_app';

DO $$
DECLARE
    v_app   uuid := (SELECT id FROM latam_v3.app_applications WHERE code = current_setting('wf.app'));
    v_bad   text;
BEGIN
    IF v_app IS NULL THEN
        RETURN;
    END IF;
    SELECT string_agg(DISTINCT x, ', ') INTO v_bad FROM (
        SELECT 'role ' || r.role FROM wf_ref r
        WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles w WHERE w.application_id = v_app AND w.code = r.role)
        UNION ALL
        SELECT 'assignee role ' || c FROM wf_ref r CROSS JOIN LATERAL unnest(array_append(r.clears, r.assignee)) c
        WHERE c IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles w WHERE w.application_id = v_app AND w.code = c AND w.role_kind = 'ASSIGNEE')
        UNION ALL
        SELECT 'status ' || s FROM wf_ref r CROSS JOIN LATERAL (VALUES (r.from_status), (r.to_status)) v (s)
        WHERE s IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states w WHERE w.application_id = v_app AND w.kind = 'STATUS' AND w.status_code = s)
        UNION ALL
        SELECT 'stage ' || r.to_stage FROM wf_ref r
        WHERE r.to_stage IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states w WHERE w.application_id = v_app AND w.kind = 'STAGE' AND w.status_code = r.to_stage)
        UNION ALL
        SELECT 'process ' || r.process FROM wf_ref r
        WHERE r.process IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_processes p WHERE lower(p.code) = lower(r.process))
        UNION ALL
        SELECT 'team ' || t FROM wf_ref r CROSS JOIN LATERAL (VALUES (r.owner_team), (r.next_team)) v (t)
        WHERE t IS NOT NULL AND t NOT IN ('=team', '=default') AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams tm WHERE lower(tm.name) = lower(t))
        UNION ALL
        SELECT 'guard ' || g FROM wf_ref r CROSS JOIN LATERAL unnest(r.guards) g
        WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_guards wg WHERE wg.code = g)
    ) bad (x);
    IF v_bad IS NOT NULL THEN
        RAISE EXCEPTION 'Workflow reference data (%): unknown %', current_setting('wf.app'), v_bad;
    END IF;

    INSERT INTO latam_v3.app_workflow_settings (application_id) VALUES (v_app) ON CONFLICT (application_id) DO NOTHING;

    INSERT INTO latam_v3.app_workflow_transitions (application_id, actor_role_id, from_state_id, process_id, path, owner_team_id, action_kind,
                                          to_state_id, to_stage_id, guard_codes, next_owner_team_id, requires_assignee_role_id,
                                          clears_assignee_role_ids, sort_order, source_ref, notes)
    SELECT v_app, ro.id, fs.id, p.id, r.path,
           CASE WHEN r.owner_team = '=team' THEN ro.team_id ELSE ot.id END,
           r.action, ts.id, sg.id, r.guards,
           CASE WHEN r.next_team = '=default' THEN ts.default_owner_team_id ELSE nt.id END,
           ar.id,
           ARRAY(SELECT w.id FROM latam_v3.app_workflow_roles w WHERE w.application_id = v_app AND w.code = ANY (r.clears)),
           (row_number() OVER (PARTITION BY r.role, r.from_status, r.process, r.path ORDER BY r.seq))::integer * 10,
           left(r.src, 100), left(r.notes, 500)
    FROM wf_ref r
    JOIN latam_v3.app_workflow_roles ro       ON ro.application_id = v_app AND ro.code = r.role
    JOIN latam_v3.app_workflow_states ts      ON ts.application_id = v_app AND ts.kind = 'STATUS' AND ts.status_code = r.to_status
    LEFT JOIN latam_v3.app_workflow_states fs ON fs.application_id = v_app AND fs.kind = 'STATUS' AND fs.status_code = r.from_status
    LEFT JOIN latam_v3.app_workflow_states sg ON sg.application_id = v_app AND sg.kind = 'STAGE'  AND sg.status_code = r.to_stage
    LEFT JOIN latam_v3.app_processes p        ON lower(p.code) = lower(r.process)
    LEFT JOIN latam_v3.app_teams ot           ON lower(ot.name) = lower(r.owner_team)
    LEFT JOIN latam_v3.app_teams nt           ON lower(nt.name) = lower(r.next_team)
    LEFT JOIN latam_v3.app_workflow_roles ar  ON ar.application_id = v_app AND ar.code = r.assignee
    ON CONFLICT DO NOTHING;
END $$;
