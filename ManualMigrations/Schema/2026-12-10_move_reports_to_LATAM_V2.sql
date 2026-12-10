-- =====================================================================
-- One-time migration: Reports tab tables move from schema app to the existing schema "LATAM_V2" (upper case).
-- Environments: every database that has app.reports (Supabase DEV: applied 2026-12-10). Run BEFORE the deployment
-- that adds "LATAM_V2" to MANAGED_SCHEMAS; that deployment then creates the report / view types and functions in
-- "LATAM_V2" and the new table "LATAM_V2".invoice_views.
--   1. the old report functions and result types in app are dropped (their bodies name app.reports; the deployment
--      recreates them in "LATAM_V2")
--   2. app.reports, app.report_views, app.report_subscriptions move with ALTER TABLE ... SET SCHEMA: rows, indexes,
--      constraints and foreign keys move with them (nothing is copied, nothing is left in app)
-- Idempotent: a table already in "LATAM_V2" is skipped; a table name already used in "LATAM_V2" by something else
-- stops the migration (CA409) instead of overwriting it. One transaction.
-- Verify: SELECT to_regclass('app.reports'), to_regclass('"LATAM_V2".reports');  -> NULL, "LATAM_V2".reports
-- =====================================================================
CREATE SCHEMA IF NOT EXISTS "LATAM_V2";
ALTER DEFAULT PRIVILEGES IN SCHEMA "LATAM_V2" REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;

DO $$
DECLARE
    v_table  text;
    r        record;
BEGIN
    -- 1. old programmability in app
    FOR r IN
        SELECT p.oid::regprocedure AS sig
        FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
        WHERE n.nspname = 'app' AND p.proname ~ '^(usp|ufn)_report_'
    LOOP
        EXECUTE format('DROP FUNCTION %s', r.sig);
    END LOOP;
    FOR r IN
        SELECT t.typname
        FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
        WHERE n.nspname = 'app' AND t.typname ~ '^udt_report_' AND t.typtype = 'c'
    LOOP
        EXECUTE format('DROP TYPE app.%I', r.typname);
    END LOOP;

    -- 2. tables (referenced tables first is not required: SET SCHEMA keeps the foreign keys)
    FOREACH v_table IN ARRAY ARRAY['reports', 'report_views', 'report_subscriptions'] LOOP
        IF to_regclass(format('app.%I', v_table)) IS NULL THEN
            CONTINUE;
        END IF;
        IF to_regclass(format('%I.%I', 'LATAM_V2', v_table)) IS NOT NULL THEN
            RAISE EXCEPTION 'Table "LATAM_V2".% already exists; app.% was not moved.', v_table, v_table USING ERRCODE = 'CA409';
        END IF;
        EXECUTE format('ALTER TABLE app.%I SET SCHEMA %I', v_table, 'LATAM_V2');
    END LOOP;
END;
$$;
