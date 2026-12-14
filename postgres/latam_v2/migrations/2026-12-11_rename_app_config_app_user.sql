-- =====================================================================
-- One-time: rename "LATAM_V2".app_config -> application_config and app_user -> application_user
-- (DB team schema change; the user asked Claude to rename and redeploy on 2026-12-11).
-- Data, columns, keys and indexes are kept: foreign keys follow a rename automatically.
-- Constraint / index names (e.g. uq_app_user_email_lower) keep their old names.
-- No BEGIN / COMMIT: run it with the functions that need it, in one transaction:
--   node postgres/tools/deploy-latam-v2.cjs --before=latam_v2/migrations/2026-12-11_rename_app_config_app_user.sql
-- Guarded, so a second run changes nothing.
-- =====================================================================
DO $$
BEGIN
    IF to_regclass('"LATAM_V2".app_config') IS NOT NULL AND to_regclass('"LATAM_V2".application_config') IS NULL THEN
        ALTER TABLE "LATAM_V2".app_config RENAME TO application_config;
    END IF;
    IF to_regclass('"LATAM_V2".app_user') IS NOT NULL AND to_regclass('"LATAM_V2".application_user') IS NULL THEN
        ALTER TABLE "LATAM_V2".app_user RENAME TO application_user;
    END IF;
END
$$;
