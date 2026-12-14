-- =====================================================================
-- One-time: the LATAM_V2 report tables still referenced the OLD schemas (app.app_modules, app_auth.users, app.statuses),
-- so no report / invoice view could be saved with LATAM_V2 app or user ids. Approved by the user on 2026-12-10.
--   1. drop the 7 foreign keys to the old schemas
--   2. remap the 2 saved rows to the new application ids (old SJO module -> SJO app, old GP module -> GP app)
--      and clear their created_by (that user is not in app_user)
--   3. new keys to LATAM_V2: module_id -> application_master(app_id), users -> app_user(user_id).
--      report_views / report_subscriptions keep 1 row each of the old user: those two keys are NOT VALID
--      (checked for new rows only; nothing deleted). status_code gets no key: statuses are picklists now.
-- Run once, in one transaction. Not part of deploy_latam_v2.sql.
-- =====================================================================
BEGIN;

ALTER TABLE "LATAM_V2".reports              DROP CONSTRAINT IF EXISTS fk_reports_module;
ALTER TABLE "LATAM_V2".reports              DROP CONSTRAINT IF EXISTS fk_reports_created_by;
ALTER TABLE "LATAM_V2".reports              DROP CONSTRAINT IF EXISTS fk_reports_status;
ALTER TABLE "LATAM_V2".invoice_views        DROP CONSTRAINT IF EXISTS fk_invoice_views_module;
ALTER TABLE "LATAM_V2".invoice_views        DROP CONSTRAINT IF EXISTS fk_invoice_views_created_by;
ALTER TABLE "LATAM_V2".report_views         DROP CONSTRAINT IF EXISTS fk_report_views_user;
ALTER TABLE "LATAM_V2".report_subscriptions DROP CONSTRAINT IF EXISTS fk_report_subscriptions_user;

UPDATE "LATAM_V2".reports
SET module_id = (SELECT app_id FROM "LATAM_V2".application_master WHERE app_code = 'SJO'), created_by = NULL
WHERE id = 'e2a32185-b2c5-494f-856f-0fa9628dd79e' AND module_id = 'ddeeaeac-4f0c-4660-9634-ff34e253136e';

UPDATE "LATAM_V2".invoice_views
SET module_id = (SELECT app_id FROM "LATAM_V2".application_master WHERE app_code = 'GP'), created_by = NULL
WHERE id = '2912a3df-b19d-4a40-9b53-fcc7b08bda8c' AND module_id = 'ef30308c-9206-41dc-9376-78287ff09233';

ALTER TABLE "LATAM_V2".reports ADD CONSTRAINT fk_reports_module
    FOREIGN KEY (module_id) REFERENCES "LATAM_V2".application_master(app_id) ON DELETE CASCADE;
ALTER TABLE "LATAM_V2".reports ADD CONSTRAINT fk_reports_created_by
    FOREIGN KEY (created_by) REFERENCES "LATAM_V2".app_user(user_id) ON DELETE SET NULL;
ALTER TABLE "LATAM_V2".invoice_views ADD CONSTRAINT fk_invoice_views_module
    FOREIGN KEY (module_id) REFERENCES "LATAM_V2".application_master(app_id) ON DELETE CASCADE;
ALTER TABLE "LATAM_V2".invoice_views ADD CONSTRAINT fk_invoice_views_created_by
    FOREIGN KEY (created_by) REFERENCES "LATAM_V2".app_user(user_id) ON DELETE SET NULL;
ALTER TABLE "LATAM_V2".report_views ADD CONSTRAINT fk_report_views_user
    FOREIGN KEY (user_id) REFERENCES "LATAM_V2".app_user(user_id) ON DELETE CASCADE NOT VALID;
ALTER TABLE "LATAM_V2".report_subscriptions ADD CONSTRAINT fk_report_subscriptions_user
    FOREIGN KEY (user_id) REFERENCES "LATAM_V2".app_user(user_id) ON DELETE CASCADE NOT VALID;

COMMIT;
