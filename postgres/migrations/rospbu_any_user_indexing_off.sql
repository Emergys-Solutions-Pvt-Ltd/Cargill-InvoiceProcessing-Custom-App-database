-- =====================================================================
-- One-time data change (H-OR-DB-002, decided by the user 2026-12-11): ROSPBU "any other user -> Indexing" is limited to team roles.
-- Deactivates the ANY_USER fallback transition that earlier reference loads inserted. The reference script no longer adds it and
-- now adds owning-team rows instead. Skips a row an admin has edited (updated_by set), so a deliberate re-activation is kept.
-- Idempotent; runs after the reference data and the audit triggers, so the change is audited.
-- =====================================================================
UPDATE app.workflow_transitions t
SET is_active = false, updated_at = now(),
    notes = left(coalesce(t.notes || ' ', '') || 'Deactivated 2026-12-11: limited to team roles (H-OR-DB-002).', 500)
FROM app.applications a, app.workflow_roles r
WHERE a.id = t.application_id AND a.code = 'rospbu'
  AND r.id = t.actor_role_id AND r.role_kind = 'ANY_USER'
  AND t.source_ref = 'ROSPBU-BRD 5.4.7 Any other user (fallback list)'
  AND t.is_active AND t.updated_by IS NULL;
