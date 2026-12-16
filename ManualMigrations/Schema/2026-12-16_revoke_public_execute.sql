-- =====================================================================
-- One-time migration: functions in the managed schemas are no longer executable by PUBLIC.
-- Environments: every database deployed before 2026-12-16 (Supabase DEV). New databases (AWS RDS) record it as
-- baselined: pre-deployment now sets the deploying role's global default (ALTER DEFAULT PRIVILEGES REVOKE EXECUTE
-- ON FUNCTIONS FROM PUBLIC), so their functions are created without it.
-- Why: the per-schema default privileges in predeploy/00_schemas.sql cannot remove the global default, so every
-- function created by a deployment was executable by PUBLIC (rule: functions are not executable by PUBLIC).
-- Pre-deployment, run by the pipeline (Build/migrate.sh). Idempotent. One transaction.
-- Verify: SELECT count(*) FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
--         WHERE n.nspname IN ('app','app_auth','gpp','sjo','rospbu','LATAM_V2') AND has_function_privilege(0::oid, p.oid, 'EXECUTE');  -> 0
-- =====================================================================
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

DO $$
DECLARE
    v_schema  text;
BEGIN
    FOREACH v_schema IN ARRAY ARRAY['app', 'app_auth', 'gpp', 'sjo', 'rospbu', 'LATAM_V2'] LOOP
        IF EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = v_schema) THEN
            EXECUTE format('REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA %I FROM PUBLIC', v_schema);
        END IF;
    END LOOP;
END $$;
