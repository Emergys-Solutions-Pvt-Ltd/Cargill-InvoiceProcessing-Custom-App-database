-- =====================================================================
-- test_latam_v3_copy - the data copy migrations/migrate_to_latam_v3.sql (old schemas -> latam_v3)
-- Needs the old schemas AND a loaded latam_v3: skipped (NOTICE) on a database without the old schemas / without the copy.
-- Read-only: only SELECTs. Run: psql -v ON_ERROR_STOP=1 -f tests/test_latam_v3_copy.sql
-- =====================================================================
DO $$
DECLARE
    v_old bigint;
    v_new bigint;
BEGIN
    IF to_regclass('gpp.gpp_invoices') IS NULL OR to_regclass('app.applications') IS NULL THEN
        RAISE NOTICE 'old schemas not present: copy test skipped.';
        RETURN;
    END IF;
    IF (SELECT count(*) FROM latam_v3.app_applications) = 0 THEN
        RAISE NOTICE 'latam_v3 not loaded (migrations/migrate_to_latam_v3.sql not run): copy test skipped.';
        RETURN;
    END IF;

    -- same number of rows (the audit tables too: the copy disables the audit triggers)
    ASSERT (SELECT count(*) FROM app.field_access_rules)   = (SELECT count(*) FROM latam_v3.app_field_access_rules),   'field_access_rules';
    ASSERT (SELECT count(*) FROM app.invoice_audit_log)    = (SELECT count(*) FROM latam_v3.app_invoice_audit_log),    'invoice_audit_log (no rows written by triggers during the copy)';
    ASSERT (SELECT count(*) FROM app.workflow_config_audit) = (SELECT count(*) FROM latam_v3.app_workflow_config_audit), 'workflow_config_audit';
    ASSERT (SELECT count(*) FROM app_auth.users)           = (SELECT count(*) FROM latam_v3.app_auth_users),           'users';
    ASSERT (SELECT count(*) FROM gpp.gpp_invoices)         = (SELECT count(*) FROM latam_v3.gpp_invoices),             'gpp_invoices';
    ASSERT (SELECT count(*) FROM sjo.sjo_invoices)         = (SELECT count(*) FROM latam_v3.sjo_invoices),             'sjo_invoices';
    ASSERT (SELECT count(*) FROM rospbu.rospbu_invoices)   = (SELECT count(*) FROM latam_v3.rospbu_invoices),          'rospbu_invoices';
    ASSERT (SELECT count(*) FROM "LATAM_V2".reports)       = (SELECT count(*) FROM latam_v3.reports),                  'reports';
    ASSERT (SELECT count(*) FROM "LATAM_V2".report_views)  = (SELECT count(*) FROM latam_v3.report_views),             'report_views';

    -- the merged attachments table: per app the same number, no row without an invoice of its app
    ASSERT (SELECT count(*) FROM gpp.invoice_attachments)    = (SELECT count(*) FROM latam_v3.invoice_attachments WHERE app_code = 'gpp'),    'attachments gpp';
    ASSERT (SELECT count(*) FROM sjo.invoice_attachments)    = (SELECT count(*) FROM latam_v3.invoice_attachments WHERE app_code = 'sjo'),    'attachments sjo';
    ASSERT (SELECT count(*) FROM rospbu.invoice_attachments) = (SELECT count(*) FROM latam_v3.invoice_attachments WHERE app_code = 'rospbu'), 'attachments rospbu';
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.invoice_attachments a
                       WHERE NOT EXISTS (SELECT 1 FROM latam_v3.gpp_invoices i WHERE a.app_code = 'gpp' AND i.id = a.invoice_id)
                         AND NOT EXISTS (SELECT 1 FROM latam_v3.sjo_invoices i WHERE a.app_code = 'sjo' AND i.id = a.invoice_id)
                         AND NOT EXISTS (SELECT 1 FROM latam_v3.rospbu_invoices i WHERE a.app_code = 'rospbu' AND i.id = a.invoice_id)), 'orphan attachments';
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.invoice_attachments a WHERE a.source_email_id IS NOT NULL AND NOT EXISTS (
                           SELECT 1 FROM latam_v3.gpp_invoice_source_emails e WHERE a.app_code = 'gpp' AND e.id = a.source_email_id AND e.invoice_id = a.invoice_id
                           UNION ALL SELECT 1 FROM latam_v3.sjo_invoice_source_emails e WHERE a.app_code = 'sjo' AND e.id = a.source_email_id AND e.invoice_id = a.invoice_id
                           UNION ALL SELECT 1 FROM latam_v3.rospbu_invoice_source_emails e WHERE a.app_code = 'rospbu' AND e.id = a.source_email_id AND e.invoice_id = a.invoice_id)),
           'attachment source email of another invoice / app';

    -- names stored as data point at latam_v3
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_master_data_entities WHERE schema_name <> 'latam_v3' OR to_regclass(format('%I.%I', schema_name, table_name)) IS NULL),
           'master_data_entities must name existing latam_v3 tables';
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_config_audit WHERE table_name NOT LIKE 'app\_%'), 'workflow_config_audit.table_name rewritten';

    -- identical rule content (same ids, same access)
    ASSERT NOT EXISTS (SELECT 1 FROM (SELECT id, access, field_key, is_active FROM app.field_access_rules EXCEPT
                                      SELECT id, access, field_key, is_active FROM latam_v3.app_field_access_rules) d), 'field_access_rules content';

    -- the old schemas were not changed by the copy: the old audit trigger is still on the old tables
    ASSERT (SELECT count(*) FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
             WHERE n.nspname IN ('gpp', 'sjo', 'rospbu') AND t.tgname LIKE 'trg\_%\_invoices\_audit' AND t.tgenabled <> 'D') = 3, 'old audit triggers still enabled';

    -- the audit trigger of latam_v3 writes the app key (not the schema name)
    ASSERT NOT EXISTS (SELECT 1 FROM latam_v3.app_invoice_audit_log WHERE app_schema NOT IN ('gpp', 'sjo', 'rospbu')), 'audit app key';

    -- field access gives the same answer in both worlds for the same user / invoice
    SELECT count(*) INTO v_old FROM app.usp_field_access_get('rospbu',
        (SELECT id FROM rospbu.rospbu_invoices ORDER BY invoice_code LIMIT 1), (SELECT id FROM app_auth.users WHERE username = 'admin'), 'invoice_details');
    SELECT count(*) INTO v_new FROM latam_v3.usp_field_access_get('rospbu',
        (SELECT id FROM latam_v3.rospbu_invoices ORDER BY invoice_code LIMIT 1), (SELECT id FROM latam_v3.app_auth_users WHERE username = 'admin'), 'invoice_details');
    ASSERT v_old = v_new AND v_new > 0, format('field access rows old %s new %s', v_old, v_new);

    RAISE NOTICE 'latam_v3 copy checks passed.';
END
$$;
