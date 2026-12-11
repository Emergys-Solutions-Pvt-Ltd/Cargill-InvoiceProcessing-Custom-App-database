-- =====================================================================
-- Data change (H-OR-DB-003, decided by the user 2026-12-11 from rules R0146 / R0152 / R0153): the ROSPBU Super User may reopen
-- a Rejected or Completed invoice to Pending VIP. Marks those two reference rules reopens_closed (the only exception to
-- "closed is final"). Other rules out of Rejected / Completed (e.g. Rejected -> Rejected) stay closed-final.
-- The move hands the invoice to Pending VIP's default team (ROSPBU VIP Team), like every Pending VIP move in the reference.
-- Skips rows an admin has edited (updated_by set). Idempotent; runs after the reference data and the audit triggers.
-- =====================================================================
UPDATE app.workflow_transitions t
SET reopens_closed = true, updated_at = now()
FROM app.applications a, app.workflow_roles r, app.workflow_states fs, app.workflow_states ts
WHERE a.id = t.application_id AND a.code = 'rospbu'
  AND r.id = t.actor_role_id AND r.code = 'SUPER_USER'
  AND fs.id = t.from_state_id AND fs.status_code IN ('Rejected', 'Completed')
  AND ts.id = t.to_state_id AND ts.status_code = 'Pending VIP'
  AND t.source_ref IN ('ROSPBU-BRD 5.4.7 Super User Rejected (reopen, ROSPBU-Q41)', 'ROSPBU-BRD 5.4.7 Super User Completed (reopen, ROSPBU-Q41)')
  AND NOT t.reopens_closed AND t.updated_by IS NULL;
