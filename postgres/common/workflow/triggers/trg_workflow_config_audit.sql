-- =====================================================================
-- Audit + access-version triggers on the workflow configuration tables (latam_v3.ufn_workflow_config_audit)
-- Re-created on every deploy (the deploy drops ufn_* with CASCADE, which drops these triggers);
-- runs after the reference data, so reference inserts are not audited.
-- =====================================================================
DO $$
DECLARE t text;
BEGIN
    FOREACH t IN ARRAY ARRAY['app_application_teams', 'app_application_processes', 'app_workflow_roles', 'app_workflow_states',
                             'app_workflow_transitions', 'app_field_access_rules']
    LOOP
        EXECUTE format('DROP TRIGGER IF EXISTS trg_%s_audit ON latam_v3.%I', t, t);
        EXECUTE format('CREATE TRIGGER trg_%s_audit AFTER INSERT OR UPDATE OR DELETE ON latam_v3.%I
                        FOR EACH ROW EXECUTE FUNCTION latam_v3.ufn_workflow_config_audit()', t, t);
    END LOOP;
END $$;
