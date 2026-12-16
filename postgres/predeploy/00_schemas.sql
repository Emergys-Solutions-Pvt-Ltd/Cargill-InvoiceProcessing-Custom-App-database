-- =====================================================================
-- Pre-deployment: database-level objects pgschema does not manage (CREATE SCHEMA, default privileges).
-- Idempotent and non-destructive; runs before the schema objects on every deployment.
--   app = common objects; app_auth, gpp, sjo, rospbu = module objects;
--   "LATAM_V2" (upper case: always quoted) = Reports tab (reports, report views / subscriptions) and invoice list views
--   (latam_v2/ folder). The schema already exists on Supabase with tables of another data model that this project
--   does not manage (excluded from pgschema by .pgschemaignore).
--   (app_auth, not auth: Supabase reserves schema auth for its own Supabase Auth tables)
-- Objects live in schemas Supabase does NOT expose through its REST API (only "public" is).
-- =====================================================================
CREATE SCHEMA IF NOT EXISTS app;
CREATE SCHEMA IF NOT EXISTS app_auth;
CREATE SCHEMA IF NOT EXISTS gpp;
CREATE SCHEMA IF NOT EXISTS sjo;
CREATE SCHEMA IF NOT EXISTS rospbu;
CREATE SCHEMA IF NOT EXISTS "LATAM_V2";

-- New functions are not executable by everyone (applies to functions the deploying role creates).
-- The global form does the work: PostgreSQL's per-schema default privileges (below) can only ADD to the global
-- defaults, so on their own they leave EXECUTE for PUBLIC. Kept for databases that already have them.
ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA app      REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA app_auth REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA gpp      REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA sjo      REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA rospbu   REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
ALTER DEFAULT PRIVILEGES IN SCHEMA "LATAM_V2" REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;
