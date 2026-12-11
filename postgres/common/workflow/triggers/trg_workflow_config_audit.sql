-- =====================================================================
-- Audit + access-version triggers on the workflow configuration tables (app.ufn_workflow_config_audit)
-- Re-created on every deploy (the deploy drops ufn_* with CASCADE, which drops these triggers);
-- runs after the reference data, so reference inserts are not audited.
-- =====================================================================
DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['application_teams', 'application_processes', 'workflow_roles', 'workflow_states',
                             'workflow_transitions', 'field_access_rules']
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%s_audit ON app.%I', t, t);
        EXECUTE format('CREATE TRIGGER trg_%s_audit AFTER INSERT OR UPDATE OR DELETE ON app.%I
                        FOR EACH ROW EXECUTE FUNCTION app.ufn_workflow_config_audit()', t, t);
    END LOOP;
END $$;
