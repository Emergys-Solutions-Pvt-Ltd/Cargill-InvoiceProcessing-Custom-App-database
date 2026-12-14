-- =====================================================================
-- Deploy the app's own objects in schema "LATAM_V2" (functions, types, views). See latam_v2/README.md.
-- Never creates, alters or drops a LATAM_V2 table and never writes data rows.
-- Run: node postgres/tools/deploy-latam-v2.cjs [--dry-run] [--only=<path part>]
--      (or psql -v ON_ERROR_STOP=1 -f postgres/deploy_latam_v2.sql)
-- Each part lists its files in dependency order.
-- =====================================================================
\set ON_ERROR_STOP on
BEGIN;
\ir latam_v2/common/_deploy_foundation.sql
\ir latam_v2/common/_deploy_common.sql
\ir latam_v2/gp/_deploy.sql
\ir latam_v2/sjo/_deploy.sql
\ir latam_v2/rospbu/_deploy.sql
\ir latam_v2/common/_deploy_reports.sql
COMMIT;
