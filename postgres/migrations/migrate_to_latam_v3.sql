-- =====================================================================
-- HISTORY: this one-time migration targets the schema's OLD name `latam_v3` (renamed to `latam` on 2026-12-18; the source schemas are dropped from 2026-12-18).
-- migrations/migrate_to_latam_v3.sql - COPY the data of the old schemas (app, app_auth, gpp, sjo, rospbu, "LATAM_V2") into latam_v3.
--
--   1. psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/deploy_schema.sql          (creates + seeds latam_v3)
--   2. psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/migrations/migrate_to_latam_v3.sql    (this file; add  -v reload=1  to run it again)
--
-- * Reads the old schemas with SELECT only: nothing old is altered, dropped or locked for writing. Rollback = DROP SCHEMA latam_v3 CASCADE.
-- * One transaction: all or nothing. Prints the counts (old / new) of every table at the end.
-- * The deploy seeds reference data (workflow, field access, master data ...) with NEW ids. This script therefore EMPTIES the
--   latam_v3 tables it copies and loads the OLD rows (their ids are referenced by invoices, assignees, history, reports).
--   Guard: it refuses to run when latam_v3 already holds invoices (somebody used latam_v3) unless  -v reload=1  is given.
-- * Column-for-column copy by column NAME (the columns both tables have); the three invoice_attachments tables become ONE
--   table (app_code = gpp | sjo | rospbu); app_master_data_entities.schema_name / table_name and
--   app_workflow_config_audit.table_name are rewritten to the latam_v3 names.
-- * The 9 legacy tables left in the old schema "app" (invoices, users, invoice_* ...) are not copied.
-- * Needs a role that can read the old schemas and write latam_v3 (no superuser needed).
-- =====================================================================
\set ON_ERROR_STOP on
\set QUIET on
SET client_min_messages = notice;
\if :{?reload}
\else
  \set reload 0
\endif

BEGIN;
SELECT set_config('latam.reload', :'reload', true) AS reload \gset

DO $mig$
DECLARE
    -- (new table in latam_v3, old schema, old table): dependency order of deploy_schema.sql
    r           record;
    v_cols      text;
    v_sel       text;
    v_sql       text;
    v_n         bigint;
    v_old_n     bigint;
    v_tot       bigint := 0;
    v_missing   text := '';
    v_reload    boolean := coalesce(nullif(current_setting('latam.reload', true), ''), '0') = '1';
    v_invoices  bigint;
    v_targets   text;
BEGIN
    CREATE TEMP TABLE mig_plan (seq serial, new_table text, old_schema text, old_table text) ON COMMIT DROP;
    INSERT INTO mig_plan (new_table, old_schema, old_table) VALUES
    ('app_teams'                         , 'app'     , 'teams'                       ),
    ('app_auth_users'                    , 'app_auth', 'users'                       ),
    ('app_applications'                  , 'app'     , 'applications'                ),
    ('app_modules'                       , 'app'     , 'app_modules'                 ),
    ('app_auth_user_applications'        , 'app_auth', 'user_applications'           ),
    ('app_settings'                      , 'app'     , 'app_settings'                ),
    ('app_team_members'                  , 'app'     , 'app_team_members'            ),
    ('app_vendors'                       , 'app'     , 'vendors'                     ),
    ('app_country_stations'              , 'app'     , 'country_stations'            ),
    ('app_countries'                     , 'app'     , 'countries'                   ),
    ('app_states'                        , 'app'     , 'states'                      ),
    ('app_cities'                        , 'app'     , 'cities'                      ),
    ('app_business_units'                , 'app'     , 'business_units'              ),
    ('app_statuses'                      , 'app'     , 'statuses'                    ),
    ('app_processes'                     , 'app'     , 'processes'                   ),
    ('app_master_data_entities'          , 'app'     , 'master_data_entities'        ),
    ('app_integrations'                  , 'app'     , 'integrations'                ),
    ('app_integration_sync_jobs'         , 'app'     , 'integration_sync_jobs'       ),
    ('app_integration_profiles'          , 'app'     , 'integration_profiles'        ),
    ('app_integration_sync_errors'       , 'app'     , 'integration_sync_errors'     ),
    ('app_integration_audit_log'         , 'app'     , 'integration_audit_log'       ),
    ('sjo_erp_systems'                   , 'sjo'     , 'erp_systems'                 ),
    ('gpp_invoices'                      , 'gpp'     , 'gpp_invoices'                ),
    ('gpp_invoice_line_items'            , 'gpp'     , 'invoice_line_items'          ),
    ('gpp_invoice_source_emails'         , 'gpp'     , 'invoice_source_emails'       ),
    ('gpp_invoice_external_refs'         , 'gpp'     , 'invoice_external_refs'       ),
    ('invoice_attachments'               , 'gpp'     , 'invoice_attachments'         ),
    ('invoice_attachments'               , 'sjo'     , 'invoice_attachments'         ),
    ('invoice_attachments'               , 'rospbu'  , 'invoice_attachments'         ),
    ('gpp_po_numbers'                    , 'gpp'     , 'gpp_po_numbers'              ),
    ('gpp_po_imputations'                , 'gpp'     , 'gpp_po_imputations'          ),
    ('sjo_invoices'                      , 'sjo'     , 'sjo_invoices'                ),
    ('sjo_invoice_line_items'            , 'sjo'     , 'invoice_line_items'          ),
    ('sjo_invoice_source_emails'         , 'sjo'     , 'invoice_source_emails'       ),
    ('sjo_invoice_external_refs'         , 'sjo'     , 'invoice_external_refs'       ),
    ('rospbu_invoices'                   , 'rospbu'  , 'rospbu_invoices'             ),
    ('rospbu_invoice_line_items'         , 'rospbu'  , 'invoice_line_items'          ),
    ('rospbu_invoice_source_emails'      , 'rospbu'  , 'invoice_source_emails'       ),
    ('rospbu_invoice_external_refs'      , 'rospbu'  , 'invoice_external_refs'       ),
    ('gpp_invoice_ccpps'                 , 'gpp'     , 'invoice_ccpps'               ),
    ('app_invoice_audit_log'             , 'app'     , 'invoice_audit_log'           ),
    ('report_folders'                    , 'LATAM_V2', 'report_folders'              ),
    ('reports'                           , 'LATAM_V2', 'reports'                     ),
    ('report_views'                      , 'LATAM_V2', 'report_views'                ),
    ('report_subscriptions'              , 'LATAM_V2', 'report_subscriptions'        ),
    ('invoice_views'                     , 'LATAM_V2', 'invoice_views'               ),
    ('report_folder_shares'              , 'LATAM_V2', 'report_folder_shares'        ),
    ('report_user_groups'                , 'LATAM_V2', 'report_user_groups'          ),
    ('report_user_group_rules'           , 'LATAM_V2', 'report_user_group_rules'     ),
    ('report_entry_options'              , 'LATAM_V2', 'report_entry_options'        ),
    ('report_entry_targets'              , 'LATAM_V2', 'report_entry_targets'        ),
    ('report_settings'                   , 'LATAM_V2', 'report_settings'             ),
    ('app_mailboxes'                     , 'app'     , 'mailboxes'                   ),
    ('app_mailbox_emails'                , 'app'     , 'mailbox_emails'              ),
    ('app_mailbox_email_attachments'     , 'app'     , 'mailbox_email_attachments'   ),
    ('app_workflow_settings'             , 'app'     , 'workflow_settings'           ),
    ('app_application_teams'             , 'app'     , 'application_teams'           ),
    ('app_application_processes'         , 'app'     , 'application_processes'       ),
    ('app_workflow_roles'                , 'app'     , 'workflow_roles'              ),
    ('app_workflow_states'               , 'app'     , 'workflow_states'             ),
    ('app_workflow_guards'               , 'app'     , 'workflow_guards'             ),
    ('app_workflow_transitions'          , 'app'     , 'workflow_transitions'        ),
    ('app_field_access_rules'            , 'app'     , 'field_access_rules'          ),
    ('app_invoice_assignees'             , 'app'     , 'invoice_assignees'           ),
    ('app_invoice_status_history'        , 'app'     , 'invoice_status_history'      ),
    ('app_workflow_config_audit'         , 'app'     , 'workflow_config_audit'       ),
    ('app_field_access_screens'          , 'app'     , 'field_access_screens'        ),
    ('app_field_access_fields'           , 'app'     , 'field_access_fields'         );

    -- ---- pre-checks ----
    IF NOT EXISTS (SELECT 1 FROM pg_namespace WHERE nspname = 'latam_v3') THEN
        RAISE EXCEPTION 'Schema latam_v3 does not exist: run deploy_schema.sql first.';
    END IF;
    FOR r IN SELECT * FROM mig_plan ORDER BY seq LOOP
        IF to_regclass(format('%I.%I', CASE WHEN r.old_schema = 'LATAM_V2' THEN 'LATAM_V2' ELSE r.old_schema END, r.old_table)) IS NULL THEN
            v_missing := v_missing || format(E'\n  old table %s.%s', r.old_schema, r.old_table);
        END IF;
        IF to_regclass(format('latam_v3.%I', r.new_table)) IS NULL THEN
            v_missing := v_missing || format(E'\n  new table latam_v3.%s (deploy_schema.sql not run?)', r.new_table);
        END IF;
    END LOOP;
    IF v_missing <> '' THEN RAISE EXCEPTION 'Tables missing:%', v_missing; END IF;

    SELECT (SELECT count(*) FROM latam_v3.gpp_invoices) + (SELECT count(*) FROM latam_v3.sjo_invoices) + (SELECT count(*) FROM latam_v3.rospbu_invoices)
      INTO v_invoices;
    IF v_invoices > 0 AND NOT v_reload THEN
        RAISE EXCEPTION 'latam_v3 already holds % invoices: refusing to overwrite it. Run again with  -v reload=1  to empty the copied tables and load again.', v_invoices;
    END IF;

    -- duplicate ids across the three attachments tables, duplicate S3 keys
    IF EXISTS (SELECT id FROM (SELECT id FROM gpp.invoice_attachments UNION ALL SELECT id FROM sjo.invoice_attachments UNION ALL SELECT id FROM rospbu.invoice_attachments) x GROUP BY id HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'Duplicate attachment ids across gpp / sjo / rospbu: stop.';
    END IF;
    IF EXISTS (SELECT 1 FROM (SELECT storage_bucket, storage_path FROM gpp.invoice_attachments WHERE storage_provider = 's3'
                              UNION ALL SELECT storage_bucket, storage_path FROM sjo.invoice_attachments WHERE storage_provider = 's3'
                              UNION ALL SELECT storage_bucket, storage_path FROM rospbu.invoice_attachments WHERE storage_provider = 's3') x
               GROUP BY storage_bucket, storage_path HAVING count(*) > 1) THEN
        RAISE EXCEPTION 'The same S3 object is used by two apps: stop.';
    END IF;

    -- ---- empty the latam_v3 tables that are copied (they only hold deploy seed rows) ----
    SELECT string_agg(DISTINCT format('latam_v3.%I', new_table), ', ') INTO v_targets FROM mig_plan;
    EXECUTE 'TRUNCATE ' || v_targets || ' RESTART IDENTITY';

    -- the audit triggers would write new audit rows for every copied row: off during the copy, on again afterwards
    FOR r IN SELECT DISTINCT c.relname FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
              WHERE n.nspname = 'latam_v3' AND NOT t.tgisinternal LOOP
        EXECUTE format('ALTER TABLE latam_v3.%I DISABLE TRIGGER USER', r.relname);
    END LOOP;

    -- ---- copy ----
    FOR r IN SELECT * FROM mig_plan ORDER BY seq LOOP
        -- columns both tables have, in the new table's order
        SELECT string_agg(format('%I', n.column_name), ', ' ORDER BY n.ordinal_position),
               string_agg(CASE
                   WHEN r.new_table = 'app_integrations' AND n.column_name = 'last_job_id' THEN 'NULL::uuid'         -- set again after app_integration_sync_jobs
                   WHEN r.new_table = 'app_master_data_entities' AND n.column_name = 'schema_name' THEN '''latam_v3'''
                   WHEN r.new_table = 'app_master_data_entities' AND n.column_name = 'table_name'
                        THEN '(CASE s.schema_name WHEN ''sjo'' THEN ''sjo_'' ELSE ''app_'' END || s.table_name)'
                   WHEN r.new_table = 'app_workflow_config_audit' AND n.column_name = 'table_name' THEN '(''app_'' || s.table_name)'
                   ELSE format('s.%I', n.column_name) END, ', ' ORDER BY n.ordinal_position)
          INTO v_cols, v_sel
          FROM information_schema.columns n
          JOIN information_schema.columns o ON o.table_schema = r.old_schema AND o.table_name = r.old_table AND o.column_name = n.column_name
         WHERE n.table_schema = 'latam_v3' AND n.table_name = r.new_table AND n.is_generated = 'NEVER';   -- generated columns are recomputed
        IF r.new_table = 'invoice_attachments' THEN
            v_cols := 'app_code, ' || v_cols;
            v_sel  := format('%L, ', r.old_schema) || v_sel;
        END IF;
        v_sql := format('INSERT INTO latam_v3.%I (%s) OVERRIDING SYSTEM VALUE SELECT %s FROM %I.%I s', r.new_table, v_cols, v_sel, r.old_schema, r.old_table);
        EXECUTE v_sql;
        GET DIAGNOSTICS v_n = ROW_COUNT;
        EXECUTE format('SELECT count(*) FROM %I.%I', r.old_schema, r.old_table) INTO v_old_n;
        IF v_n <> v_old_n THEN RAISE EXCEPTION 'Row count differs for %.%: old %, copied %', r.old_schema, r.old_table, v_old_n, v_n; END IF;
        v_tot := v_tot + v_n;

        IF r.new_table = 'app_integration_sync_jobs' THEN
            UPDATE latam_v3.app_integrations i SET last_job_id = o.last_job_id FROM app.integrations o WHERE o.id = i.id AND o.last_job_id IS NOT NULL;
        END IF;
    END LOOP;

    FOR r IN SELECT DISTINCT c.relname FROM pg_trigger t JOIN pg_class c ON c.oid = t.tgrelid JOIN pg_namespace n ON n.oid = c.relnamespace
              WHERE n.nspname = 'latam_v3' AND NOT t.tgisinternal LOOP
        EXECUTE format('ALTER TABLE latam_v3.%I ENABLE TRIGGER USER', r.relname);
    END LOOP;

    -- the identity of the audit log continues after the copied rows
    PERFORM setval(pg_get_serial_sequence('latam_v3.app_invoice_audit_log', 'event_seq'),
                   greatest((SELECT coalesce(max(event_seq), 0) FROM latam_v3.app_invoice_audit_log), 1),
                   (SELECT count(*) > 0 FROM latam_v3.app_invoice_audit_log));

    -- ---- checks ----
    IF (SELECT count(*) FROM latam_v3.invoice_attachments) <>
       (SELECT count(*) FROM gpp.invoice_attachments) + (SELECT count(*) FROM sjo.invoice_attachments) + (SELECT count(*) FROM rospbu.invoice_attachments) THEN
        RAISE EXCEPTION 'invoice_attachments: the merged table does not hold the sum of the three old tables.';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.invoice_attachments a WHERE NOT EXISTS (
            SELECT 1 FROM latam_v3.gpp_invoices i WHERE a.app_code = 'gpp' AND i.id = a.invoice_id
            UNION ALL SELECT 1 FROM latam_v3.sjo_invoices i WHERE a.app_code = 'sjo' AND i.id = a.invoice_id
            UNION ALL SELECT 1 FROM latam_v3.rospbu_invoices i WHERE a.app_code = 'rospbu' AND i.id = a.invoice_id)) THEN
        RAISE EXCEPTION 'invoice_attachments: a row points at an invoice that does not exist in its app.';
    END IF;
    RAISE NOTICE 'latam_v3 loaded: % tables, % rows copied (attachments merged: % rows).', (SELECT count(*) FROM mig_plan WHERE new_table <> 'invoice_attachments') + 1, v_tot,
                 (SELECT count(*) FROM latam_v3.invoice_attachments);
END
$mig$;

COMMIT;

ANALYZE;
-- counts old / new (the legacy app.* tables are not part of it)
SELECT p.new_table AS latam_v3_table, p.old_schema || '.' || p.old_table AS old_table,
       (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from %I.%I', p.old_schema, p.old_table), false, true, '')))[1]::text::bigint AS old_rows,
       (xpath('/row/c/text()', query_to_xml(format('select count(*) as c from latam_v3.%I %s', p.new_table, CASE WHEN p.new_table = 'invoice_attachments' THEN format('where app_code = %L', p.old_schema) ELSE '' END), false, true, '')))[1]::text::bigint AS new_rows
FROM (VALUES
    ('app_teams'                         , 'app'     , 'teams'                       ),
    ('app_auth_users'                    , 'app_auth', 'users'                       ),
    ('app_applications'                  , 'app'     , 'applications'                ),
    ('app_modules'                       , 'app'     , 'app_modules'                 ),
    ('app_auth_user_applications'        , 'app_auth', 'user_applications'           ),
    ('app_settings'                      , 'app'     , 'app_settings'                ),
    ('app_team_members'                  , 'app'     , 'app_team_members'            ),
    ('app_vendors'                       , 'app'     , 'vendors'                     ),
    ('app_country_stations'              , 'app'     , 'country_stations'            ),
    ('app_countries'                     , 'app'     , 'countries'                   ),
    ('app_states'                        , 'app'     , 'states'                      ),
    ('app_cities'                        , 'app'     , 'cities'                      ),
    ('app_business_units'                , 'app'     , 'business_units'              ),
    ('app_statuses'                      , 'app'     , 'statuses'                    ),
    ('app_processes'                     , 'app'     , 'processes'                   ),
    ('app_master_data_entities'          , 'app'     , 'master_data_entities'        ),
    ('app_integrations'                  , 'app'     , 'integrations'                ),
    ('app_integration_sync_jobs'         , 'app'     , 'integration_sync_jobs'       ),
    ('app_integration_profiles'          , 'app'     , 'integration_profiles'        ),
    ('app_integration_sync_errors'       , 'app'     , 'integration_sync_errors'     ),
    ('app_integration_audit_log'         , 'app'     , 'integration_audit_log'       ),
    ('sjo_erp_systems'                   , 'sjo'     , 'erp_systems'                 ),
    ('gpp_invoices'                      , 'gpp'     , 'gpp_invoices'                ),
    ('gpp_invoice_line_items'            , 'gpp'     , 'invoice_line_items'          ),
    ('gpp_invoice_source_emails'         , 'gpp'     , 'invoice_source_emails'       ),
    ('gpp_invoice_external_refs'         , 'gpp'     , 'invoice_external_refs'       ),
    ('invoice_attachments'               , 'gpp'     , 'invoice_attachments'         ),
    ('invoice_attachments'               , 'sjo'     , 'invoice_attachments'         ),
    ('invoice_attachments'               , 'rospbu'  , 'invoice_attachments'         ),
    ('gpp_po_numbers'                    , 'gpp'     , 'gpp_po_numbers'              ),
    ('gpp_po_imputations'                , 'gpp'     , 'gpp_po_imputations'          ),
    ('sjo_invoices'                      , 'sjo'     , 'sjo_invoices'                ),
    ('sjo_invoice_line_items'            , 'sjo'     , 'invoice_line_items'          ),
    ('sjo_invoice_source_emails'         , 'sjo'     , 'invoice_source_emails'       ),
    ('sjo_invoice_external_refs'         , 'sjo'     , 'invoice_external_refs'       ),
    ('rospbu_invoices'                   , 'rospbu'  , 'rospbu_invoices'             ),
    ('rospbu_invoice_line_items'         , 'rospbu'  , 'invoice_line_items'          ),
    ('rospbu_invoice_source_emails'      , 'rospbu'  , 'invoice_source_emails'       ),
    ('rospbu_invoice_external_refs'      , 'rospbu'  , 'invoice_external_refs'       ),
    ('gpp_invoice_ccpps'                 , 'gpp'     , 'invoice_ccpps'               ),
    ('app_invoice_audit_log'             , 'app'     , 'invoice_audit_log'           ),
    ('report_folders'                    , 'LATAM_V2', 'report_folders'              ),
    ('reports'                           , 'LATAM_V2', 'reports'                     ),
    ('report_views'                      , 'LATAM_V2', 'report_views'                ),
    ('report_subscriptions'              , 'LATAM_V2', 'report_subscriptions'        ),
    ('invoice_views'                     , 'LATAM_V2', 'invoice_views'               ),
    ('report_folder_shares'              , 'LATAM_V2', 'report_folder_shares'        ),
    ('report_user_groups'                , 'LATAM_V2', 'report_user_groups'          ),
    ('report_user_group_rules'           , 'LATAM_V2', 'report_user_group_rules'     ),
    ('report_entry_options'              , 'LATAM_V2', 'report_entry_options'        ),
    ('report_entry_targets'              , 'LATAM_V2', 'report_entry_targets'        ),
    ('report_settings'                   , 'LATAM_V2', 'report_settings'             ),
    ('app_mailboxes'                     , 'app'     , 'mailboxes'                   ),
    ('app_mailbox_emails'                , 'app'     , 'mailbox_emails'              ),
    ('app_mailbox_email_attachments'     , 'app'     , 'mailbox_email_attachments'   ),
    ('app_workflow_settings'             , 'app'     , 'workflow_settings'           ),
    ('app_application_teams'             , 'app'     , 'application_teams'           ),
    ('app_application_processes'         , 'app'     , 'application_processes'       ),
    ('app_workflow_roles'                , 'app'     , 'workflow_roles'              ),
    ('app_workflow_states'               , 'app'     , 'workflow_states'             ),
    ('app_workflow_guards'               , 'app'     , 'workflow_guards'             ),
    ('app_workflow_transitions'          , 'app'     , 'workflow_transitions'        ),
    ('app_field_access_rules'            , 'app'     , 'field_access_rules'          ),
    ('app_invoice_assignees'             , 'app'     , 'invoice_assignees'           ),
    ('app_invoice_status_history'        , 'app'     , 'invoice_status_history'      ),
    ('app_workflow_config_audit'         , 'app'     , 'workflow_config_audit'       ),
    ('app_field_access_screens'          , 'app'     , 'field_access_screens'        ),
    ('app_field_access_fields'           , 'app'     , 'field_access_fields'         )
) AS p(new_table, old_schema, old_table)
ORDER BY 1, 2;
\echo 'Done: latam_v3 holds a copy of the old data. The old schemas were not changed.'
