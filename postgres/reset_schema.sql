-- =====================================================================
-- Cargill LATAM Invoice Workflow - DESTRUCTIVE reset for dev / demo databases.
-- Drops schema latam_v3 ONLY (ALL latam_v3 DATA IS LOST) and recreates it via deploy_schema.sql.
-- The old schemas (app, app_auth, gpp, sjo, rospbu, "LATAM_V2") and public / auth / storage are never touched.
-- Follow with seed/seed.sql for demo data (or migrations/migrate_to_latam_v3.sql to copy the old data in):
--   psql "<connection>" -f database/postgres/reset_schema.sql
--   psql "<connection>" -f database/postgres/seed.sql
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

DROP SCHEMA IF EXISTS latam_v3 CASCADE;
\echo 'Dropped schema latam_v3'

\ir deploy_schema.sql
