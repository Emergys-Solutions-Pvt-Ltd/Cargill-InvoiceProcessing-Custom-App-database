-- =====================================================================
-- One-time: add the soft-delete columns app_deleted_by / app_deleted_at back to every
-- "LATAM_V2" table that has the app_* audit columns (the user asked Claude on 2026-12-14).
-- The DB team had renamed app_deleted_* to app_updated_*; the functions filter on
-- app_deleted_at IS NULL, so every list/get failed with "column ... app_deleted_at does not exist".
-- Only ADDs nullable columns (no default, no data change): existing rows stay "not deleted".
-- Same types as app_updated_by / app_updated_at: varchar(100) / timestamptz.
-- ADD COLUMN IF NOT EXISTS, so a second run (or the DB team's own script) changes nothing.
-- No BEGIN / COMMIT: run it with the functions and views that need it, in one transaction:
--   node postgres/tools/deploy-latam-v2.cjs --before=latam_v2/migrations/2026-12-14_add_app_deleted_columns.sql
-- =====================================================================
DO $$
DECLARE
    t text;
BEGIN
    FOR t IN
        SELECT c.table_name
          FROM information_schema.columns c
          JOIN information_schema.tables tb USING (table_schema, table_name)
         WHERE c.table_schema = 'LATAM_V2' AND tb.table_type = 'BASE TABLE' AND c.column_name = 'app_updated_at'
         ORDER BY 1
    LOOP
        EXECUTE format('ALTER TABLE "LATAM_V2".%I ADD COLUMN IF NOT EXISTS app_deleted_by varchar(100), ADD COLUMN IF NOT EXISTS app_deleted_at timestamptz', t);
    END LOOP;
END
$$;
