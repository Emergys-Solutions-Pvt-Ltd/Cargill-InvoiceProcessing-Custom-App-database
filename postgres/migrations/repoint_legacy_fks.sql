-- =====================================================================
-- One-time: repoint foreign keys that still reference the legacy tables app.users / app.invoices
-- Databases created before the users moved to app_auth.users and the invoices were split per app still have
-- these constraints pointing at the old tables. The table files only add a key when no key of that name exists,
-- so deploy_schema.sql never corrected them. Symptom: Settings > Admin Configuration "Add Member" fails for any
-- e-mail that matches a user (fk_team_members_user), and integration / mailbox writes fail the same way.
--   * user keys: dropped and re-added on app_auth.users (as the table files define them). A value that is not an
--     app_auth.users id (dangling) is set to NULL first and reported with a NOTICE; all columns are nullable.
--   * fk_mailbox_emails_invoice: dropped (invoice_id is app-specific after the split: no FK, see 30_mailbox_emails.sql).
-- The legacy tables themselves are NOT touched. No-op on a database whose keys are already correct (or absent).
-- =====================================================================
DO $$
DECLARE
    r       record;
    v_rows  integer;
BEGIN
    FOR r IN SELECT * FROM (VALUES
            ('app', 'app_team_members',      'fk_team_members_user',        'user_id',       ''),
            ('app', 'app_settings',          'fk_app_settings_user',        'updated_by',    ''),
            ('app', 'integrations',          'fk_integrations_created_by',  'created_by',    ' ON DELETE SET NULL'),
            ('app', 'integrations',          'fk_integrations_updated_by',  'updated_by',    ' ON DELETE SET NULL'),
            ('app', 'integration_sync_jobs', 'fk_sync_jobs_requested_by',   'requested_by',  ' ON DELETE SET NULL'),
            ('app', 'integration_audit_log', 'fk_integration_audit_actor',  'actor_user_id', ' ON DELETE SET NULL')
        ) v (sch, tbl, con, col, on_delete)
    LOOP
        CONTINUE WHEN NOT EXISTS (
            SELECT 1 FROM pg_constraint c
            WHERE c.conname = r.con AND c.conrelid = format('%I.%I', r.sch, r.tbl)::regclass
              AND c.confrelid <> 'app_auth.users'::regclass);

        EXECUTE format('UPDATE %I.%I t SET %I = NULL WHERE t.%I IS NOT NULL
                          AND NOT EXISTS (SELECT 1 FROM app_auth.users u WHERE u.id = t.%I)',
                       r.sch, r.tbl, r.col, r.col, r.col);
        GET DIAGNOSTICS v_rows = ROW_COUNT;
        IF v_rows > 0 THEN
            RAISE NOTICE 'repoint_legacy_fks: %.%.% - % value(s) were not app_auth.users ids and were set to NULL',
                r.sch, r.tbl, r.col, v_rows;
        END IF;

        EXECUTE format('ALTER TABLE %I.%I DROP CONSTRAINT %I', r.sch, r.tbl, r.con);
        EXECUTE format('ALTER TABLE %I.%I ADD CONSTRAINT %I FOREIGN KEY (%I) REFERENCES app_auth.users (id)%s',
                       r.sch, r.tbl, r.con, r.col, r.on_delete);
    END LOOP;

    IF EXISTS (SELECT 1 FROM pg_constraint
               WHERE conname = 'fk_mailbox_emails_invoice' AND conrelid = 'app.mailbox_emails'::regclass) THEN
        ALTER TABLE app.mailbox_emails DROP CONSTRAINT fk_mailbox_emails_invoice;
    END IF;
END $$;
