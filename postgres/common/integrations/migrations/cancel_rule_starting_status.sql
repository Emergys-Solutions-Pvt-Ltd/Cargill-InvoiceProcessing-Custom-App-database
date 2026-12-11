-- =====================================================================
-- One-time data change (H-BE-DB-002, user decision "Starting status", D-DB-007): extraction profiles saved by the old templates
-- cancel only invoices in 'Pending' (cancellation_rule.onlyWhenStatusIn = ["Pending"]). New invoices now start in the app's
-- starting status, so that rule never matches. Rewrites it to [] (= the starting status) for profiles whose application has one,
-- and writes one integration_audit_log row per integration changed. Idempotent: a second run finds nothing.
-- Runs after the workflow reference data (it needs the initial states).
-- =====================================================================
WITH changed AS (
    UPDATE app.integration_profiles p
    SET cancellation_rule = jsonb_set(p.cancellation_rule, '{onlyWhenStatusIn}', '[]'::jsonb), updated_at = now()
    FROM app.app_modules m
    WHERE m.id = p.module_id
      AND p.cancellation_rule -> 'onlyWhenStatusIn' = '["Pending"]'::jsonb
      AND app.ufn_workflow_has_initial_status(m.application_id)
    RETURNING p.integration_id, p.id, p.name
)
INSERT INTO app.integration_audit_log (integration_id, actor_user_id, action, details)
SELECT c.integration_id, NULL, 'profile_migrated',
       jsonb_build_object('change', 'cancellation_rule.onlyWhenStatusIn ["Pending"] -> [] (starting status)', 'handoff', 'H-BE-DB-002',
                          'profiles', jsonb_agg(jsonb_build_object('id', c.id, 'name', c.name)))
FROM changed c
GROUP BY c.integration_id;
