-- =====================================================================
-- Cargill LATAM Invoice Workflow - create OR update the PostgreSQL schema (Supabase / PostgreSQL 14+)
--
-- Safe to run repeatedly and atomic (one transaction): table scripts create
-- missing tables and apply their guarded UPGRADES sections; no data is dropped.
-- Programmability (usp_ functions, vw_ views, udt_ types) is dropped and recreated in every module schema.
--
--   psql "host=... port=5432 dbname=postgres user=... sslmode=require" -f database/postgres/deploy_schema.sql
--
-- Everything lives in ONE schema, latam (single-schema design). Names carry the module / app prefix:
--   app_*        shared tables / functions (apps, teams, master data, workflow, integrations, ...)
--   app_auth_*   users, user applications, usp_user_*   (sign-in, User Access Management)
--   gp_* ros_* rospbu_* sjo_* sf_*   Salesforce sheet tables (the invoice data, column names = Excel headers); *_invoice_app = app companions;
--   usp_gpp/sjo/rospbu_* / vw_* / udt_* objects read and write them (the app API names are unchanged)
--   report_*, invoice_views, usp_report_*, usp_invoice_view_*   report builder and saved list views
-- The files mirror the Postgres catalog: latam/{extensions,types,tables,views,materialized_views,functions,trigger_functions,
-- triggers,sequences}/ (FLAT, one object per file, file name = object name); reference data in seed/.
-- This file is the only entry point: it lists every file explicitly, in dependency order (tables first). It never touches the old
-- schemas (app, app_auth, gpp, sjo, rospbu, "LATAM_V2"); migrations/migrate_to_latam_v3.sql copies their data into latam.
--
-- latam is not exposed through Supabase's auto-generated REST API (only "public" is): tables are reachable only via this backend.
-- =====================================================================
\set ON_ERROR_STOP on
\set QUIET on
SET client_min_messages = warning;

BEGIN;

-- ONE schema for everything: latam (single-schema design; was latam_v3 until 2026-12-18). Object names carry the module / app
-- prefix instead (app_*, app_auth_*, gpp_*, sjo_*, rospbu_*; the report tables and invoice_views keep their names).
-- The old schemas (app, app_auth, gpp, sjo, rospbu, "LATAM_V2") are NOT touched by this file: they keep working side by side
-- and are filled into latam by migrations/migrate_to_latam_v3.sql.
CREATE SCHEMA IF NOT EXISTS latam;
-- New functions are not executable by everyone by default (no effect on PUBLIC today: see cargill-blockers.md; no role restrictions yet)
ALTER DEFAULT PRIVILEGES IN SCHEMA latam REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC;


-- ---- Tables (dependency order) ----
\ir latam/tables/app_auth_users.sql
\ir latam/tables/app_applications.sql
\ir latam/tables/app_modules.sql
\ir latam/tables/app_auth_user_applications.sql
\ir latam/tables/app_teams.sql
\ir latam/tables/app_settings.sql
\ir latam/tables/app_team_members.sql
\ir latam/tables/app_vendors.sql
\ir latam/tables/app_country_stations.sql

-- ---- Master data (Settings > Configuration) ----
\ir latam/tables/app_countries.sql
\ir latam/tables/app_states.sql
\ir latam/tables/app_cities.sql
\ir latam/tables/app_business_units.sql
\ir latam/tables/app_statuses.sql
\ir latam/tables/app_processes.sql
\ir latam/tables/app_master_data_entities.sql
\ir latam/tables/app_picklist_master.sql
\ir latam/tables/app_picklist_value_master.sql

-- ---- Invoice integrations (Settings > SAP Configuration, background sync) ----
\ir latam/tables/app_integrations.sql
\ir latam/tables/app_integration_profiles.sql
\ir latam/tables/app_integration_sync_jobs.sql
\ir latam/tables/app_integration_sync_errors.sql
\ir latam/tables/app_integration_audit_log.sql
\ir latam/tables/sjo_erp_systems.sql

-- ---- Salesforce sheet tables (the invoice data: GP, ROSPBU, SJO + shared sf_* / CUIT lookups); columns = the Excel sheet headers ----
\ir latam/tables/sf_user.sql
\ir latam/tables/sf_profile.sql
\ir latam/tables/sf_group.sql
\ir latam/tables/sf_group_member.sql
\ir latam/tables/sf_permission_set.sql
\ir latam/tables/sf_permission_set_assignment.sql
\ir latam/tables/sf_report.sql
\ir latam/tables/sf_email_template.sql
\ir latam/tables/sf_document.sql
\ir latam/tables/sf_attachment.sql
\ir latam/tables/ros_cuit.sql
\ir latam/tables/rospbu_cuit.sql
\ir latam/tables/sjo_cuit.sql
\ir latam/tables/gp_invoice.sql
\ir latam/tables/gp_rejected_invoice.sql
\ir latam/tables/gp_ccpp.sql
\ir latam/tables/gp_code_of_imputation.sql
\ir latam/tables/gp_country_station_branch_plant_mapping.sql
\ir latam/tables/gp_pending_matrix.sql
\ir latam/tables/gp_po_entry_imputation_table.sql
\ir latam/tables/gp_po_number.sql
\ir latam/tables/rospbu_invoice.sql
\ir latam/tables/rospbu_invoice__history.sql
\ir latam/tables/rospbu_code_table.sql
\ir latam/tables/rospbu_configuration_data.sql
\ir latam/tables/sjo_invoice.sql
\ir latam/tables/sjo_invoice__history.sql
\ir latam/tables/sjo_invoice_custom_history.sql
\ir latam/tables/sjo_code_table.sql
\ir latam/tables/sjo_configuration_data.sql
-- ---- ONE attachments table for all apps (app_code) ----
\ir latam/tables/invoice_attachments.sql
\ir latam/tables/app_invoice_audit_log.sql

-- ---- Reports tab and invoice list views (schema "LATAM_V2") ----
\ir latam/tables/reports.sql
\ir latam/tables/report_views.sql
\ir latam/tables/report_subscriptions.sql
\ir latam/tables/invoice_views.sql
\ir latam/tables/report_folders.sql
\ir latam/tables/report_folder_shares.sql
\ir latam/tables/report_user_groups.sql
\ir latam/tables/report_user_group_rules.sql
\ir latam/tables/report_entry_options.sql
\ir latam/tables/report_entry_targets.sql
\ir latam/tables/report_settings.sql


-- ---- Mailbox inbox (background email reading, Inbox page) ----
\ir latam/tables/app_mailboxes.sql
\ir latam/tables/app_mailbox_emails.sql
\ir latam/tables/app_mailbox_email_attachments.sql

-- ---- App companions of the invoice sheet tables (app invoice id, row_version, team / assignee, source e-mail, ERP reference) ----
\ir latam/tables/gp_invoice_app.sql
\ir latam/tables/sjo_invoice_app.sql
\ir latam/tables/rospbu_invoice_app.sql


-- ---- Workflow configuration and status engine (phase 1) ----
\ir latam/tables/app_workflow_settings.sql
\ir latam/tables/app_application_teams.sql
\ir latam/tables/app_application_processes.sql
\ir latam/tables/app_workflow_roles.sql
\ir latam/tables/app_workflow_states.sql
\ir latam/tables/app_workflow_guards.sql
\ir latam/tables/app_workflow_transitions.sql
\ir latam/tables/app_field_access_rules.sql
\ir latam/tables/app_invoice_assignees.sql
\ir latam/tables/app_invoice_status_history.sql
\ir latam/tables/app_workflow_config_audit.sql
\ir latam/tables/app_field_access_screens.sql
\ir latam/tables/app_field_access_fields.sql


-- ---- Rebuild programmability: functions, views and composite types ----
DO $$
DECLARE r record;
BEGIN
    FOR r IN SELECT p.oid::regprocedure AS sig
             FROM pg_proc p JOIN pg_namespace n ON n.oid = p.pronamespace
             WHERE n.nspname = 'latam' AND (p.proname LIKE 'usp\_%' OR p.proname LIKE 'ufn\_%')
    LOOP
        EXECUTE format('DROP FUNCTION %s CASCADE', r.sig);
    END LOOP;
    FOR r IN SELECT schemaname, viewname FROM pg_views
             WHERE schemaname = 'latam' AND viewname LIKE 'vw\_%'
    LOOP
        EXECUTE format('DROP VIEW %I.%I CASCADE', r.schemaname, r.viewname);
    END LOOP;
    FOR r IN SELECT n.nspname, t.typname FROM pg_type t JOIN pg_namespace n ON n.oid = t.typnamespace
             WHERE n.nspname = 'latam' AND t.typtype = 'c' AND t.typname LIKE 'udt\_%'
    LOOP
        EXECUTE format('DROP TYPE %I.%I CASCADE', r.nspname, r.typname);
    END LOOP;
END $$;


-- ---- Request types ----
\ir latam/types/udt_integration_profile_input.sql
\ir latam/types/udt_external_invoice_input.sql
\ir latam/types/udt_sync_error_input.sql
\ir latam/types/udt_application_team_input.sql
\ir latam/types/udt_workflow_role_input.sql
\ir latam/types/udt_workflow_state_input.sql
\ir latam/types/udt_workflow_transition_input.sql
\ir latam/types/udt_field_access_rule_input.sql

-- ---- Response types (nested types first) ----
\ir latam/types/udt_code_result.sql
\ir latam/types/udt_row_count_result.sql
\ir latam/types/udt_application_result.sql
\ir latam/types/udt_app_module_result.sql
\ir latam/types/udt_user_result.sql
\ir latam/types/udt_user_login_result.sql
\ir latam/types/udt_user_list_result.sql
\ir latam/types/udt_user_preferences_result.sql
\ir latam/types/udt_invoice_audit_result.sql
\ir latam/types/udt_invoice_result.sql
\ir latam/types/udt_attachment_result.sql
\ir latam/types/udt_line_item_result.sql
\ir latam/types/udt_gpp_ccpp_result.sql
\ir latam/types/udt_invoice_email_result.sql
\ir latam/types/udt_gpp_invoice_sf_fields_result.sql
\ir latam/types/udt_invoice_sjo_fields_result.sql
\ir latam/types/udt_invoice_sjo_details_result.sql
\ir latam/types/udt_invoice_rospbu_details_result.sql
\ir latam/types/udt_gpp_invoice_input.sql
\ir latam/types/udt_gpp_invoice_list_result.sql
\ir latam/types/udt_gpp_invoice_detail_result.sql
\ir latam/types/udt_sjo_invoice_input.sql
\ir latam/types/udt_sjo_invoice_list_result.sql
\ir latam/types/udt_sjo_invoice_detail_result.sql
\ir latam/types/udt_rospbu_invoice_input.sql
\ir latam/types/udt_rospbu_invoice_list_result.sql
\ir latam/types/udt_rospbu_invoice_detail_result.sql
\ir latam/types/udt_app_settings_result.sql
\ir latam/types/udt_team_member_result.sql
\ir latam/types/udt_team_member_list_result.sql
\ir latam/types/udt_app_member_list_result.sql
\ir latam/types/udt_lookup_value_result.sql
\ir latam/types/udt_vendor_result.sql
\ir latam/types/udt_lookups_result.sql
\ir latam/types/udt_master_data_entity_result.sql
\ir latam/types/udt_master_data_result.sql
\ir latam/types/udt_master_data_list_result.sql
\ir latam/types/udt_master_data_option_result.sql
\ir latam/types/udt_integration_profile_result.sql
\ir latam/types/udt_integration_result.sql
\ir latam/types/udt_integration_secret_result.sql
\ir latam/types/udt_sync_job_result.sql
\ir latam/types/udt_sync_job_list_result.sql
\ir latam/types/udt_sync_error_list_result.sql
\ir latam/types/udt_sync_row_outcome_result.sql
\ir latam/types/udt_sync_invoice_apply_result.sql
\ir latam/types/udt_integration_summary_result.sql
\ir latam/types/udt_mailbox_result.sql
\ir latam/types/udt_mailbox_attachment_result.sql
\ir latam/types/udt_mailbox_email_result.sql
\ir latam/types/udt_mailbox_detail_result.sql
\ir latam/types/udt_mailbox_list_result.sql
\ir latam/types/udt_mailbox_email_list_result.sql
\ir latam/types/udt_mailbox_email_detail_result.sql
\ir latam/types/udt_mailbox_option_result.sql
\ir latam/types/udt_workflow_settings_result.sql
\ir latam/types/udt_application_team_result.sql
\ir latam/types/udt_application_process_result.sql
\ir latam/types/udt_workflow_role_result.sql
\ir latam/types/udt_workflow_state_result.sql
\ir latam/types/udt_workflow_transition_result.sql
\ir latam/types/udt_workflow_transition_list_result.sql
\ir latam/types/udt_field_access_rule_result.sql
\ir latam/types/udt_field_access_rule_list_result.sql
\ir latam/types/udt_workflow_config_audit_list_result.sql
\ir latam/types/udt_workflow_option_result.sql
\ir latam/types/udt_invoice_transition_result.sql
\ir latam/types/udt_field_access_result.sql
\ir latam/types/udt_invoice_status_history_result.sql

-- ---- Lookup helpers, audit writer, compatibility views over the Salesforce sheet tables ----
\ir latam/functions/_compat_all.sql

-- ---- Helper functions & views ----
\ir latam/functions/ufn_like_contains.sql
\ir latam/functions/ufn_invoice_audit_label.sql
\ir latam/trigger_functions/ufn_invoice_audit_trigger.sql
\ir latam/functions/ufn_master_data_select_sql.sql
\ir latam/functions/ufn_invoice_sjo_fields.sql
\ir latam/functions/ufn_invoice_sjo_details.sql
\ir latam/functions/ufn_invoice_rospbu_fields.sql
\ir latam/functions/ufn_invoice_rospbu_details.sql
\ir latam/functions/ufn_integration_row.sql
\ir latam/functions/ufn_sync_job_row.sql
\ir latam/functions/ufn_external_ref_count.sql
\ir latam/functions/ufn_mailbox_row.sql
\ir latam/functions/ufn_workflow_app_resolve.sql
\ir latam/functions/ufn_workflow_invoice_get.sql
\ir latam/functions/ufn_workflow_user_roles.sql
\ir latam/functions/ufn_workflow_guard_check.sql
\ir latam/functions/ufn_workflow_options.sql
\ir latam/functions/ufn_workflow_has_initial_status.sql
\ir latam/functions/ufn_workflow_initial_status.sql
\ir latam/trigger_functions/ufn_workflow_config_audit.sql
\ir latam/functions/ufn_field_access_condition_check.sql
\ir latam/functions/ufn_field_access_condition_match.sql
\ir latam/views/vw_workflow_transitions.sql
\ir latam/views/vw_field_access_rules.sql
\ir latam/views/vw_user_summary.sql
\ir latam/views/vw_gpp_invoice_summary.sql
\ir latam/views/vw_sjo_invoice_summary.sql
\ir latam/views/vw_rospbu_invoice_summary.sql

-- ---- Stored functions ("procedures") ----
\ir latam/functions/usp_application_list.sql
\ir latam/functions/usp_app_module_get_by_slug.sql
\ir latam/functions/usp_app_module_list.sql

\ir latam/functions/usp_user_get_for_login.sql
\ir latam/functions/usp_user_get_by_id.sql
\ir latam/functions/usp_user_touch_last_login.sql
\ir latam/functions/usp_user_list.sql
\ir latam/functions/usp_user_create.sql
\ir latam/functions/usp_user_update.sql
\ir latam/functions/usp_user_delete.sql
\ir latam/functions/usp_user_preferences_get.sql
\ir latam/functions/usp_user_preferences_update.sql

\ir latam/functions/usp_gpp_invoice_list.sql
\ir latam/functions/usp_gpp_invoice_get_by_code.sql
\ir latam/functions/usp_gpp_invoice_create_batch.sql
\ir latam/functions/usp_gpp_invoice_update_status.sql
\ir latam/functions/usp_gpp_invoice_update_details.sql
\ir latam/functions/usp_gpp_invoice_send_to_previous_team.sql
\ir latam/functions/usp_gpp_attachment_add.sql
\ir latam/functions/usp_gpp_attachment_get_by_id.sql
\ir latam/functions/usp_gpp_attachment_list_by_provider.sql
\ir latam/functions/usp_gpp_attachment_set_storage.sql
\ir latam/functions/usp_gpp_attachment_storage_context.sql
\ir latam/functions/usp_gpp_sync_invoice_apply.sql
\ir latam/functions/usp_gpp_integration_invoices_without_attachment.sql
\ir latam/functions/usp_gpp_invoice_audit_list.sql
\ir latam/functions/usp_sjo_invoice_list.sql
\ir latam/functions/usp_sjo_invoice_get_by_code.sql
\ir latam/functions/usp_sjo_invoice_create_batch.sql
\ir latam/functions/usp_sjo_invoice_update_status.sql
\ir latam/functions/usp_sjo_invoice_update_details.sql
\ir latam/functions/usp_sjo_invoice_send_to_previous_team.sql
\ir latam/functions/usp_sjo_attachment_add.sql
\ir latam/functions/usp_sjo_attachment_get_by_id.sql
\ir latam/functions/usp_sjo_attachment_list_by_provider.sql
\ir latam/functions/usp_sjo_attachment_set_storage.sql
\ir latam/functions/usp_sjo_attachment_storage_context.sql
\ir latam/functions/usp_sjo_sync_invoice_apply.sql
\ir latam/functions/usp_sjo_integration_invoices_without_attachment.sql
\ir latam/functions/usp_sjo_invoice_audit_list.sql
\ir latam/functions/usp_rospbu_invoice_list.sql
\ir latam/functions/usp_rospbu_invoice_get_by_code.sql
\ir latam/functions/usp_rospbu_invoice_create_batch.sql
\ir latam/functions/usp_rospbu_invoice_update_status.sql
\ir latam/functions/usp_rospbu_invoice_update_details.sql
\ir latam/functions/usp_rospbu_invoice_send_to_previous_team.sql
\ir latam/functions/usp_rospbu_attachment_add.sql
\ir latam/functions/usp_rospbu_attachment_get_by_id.sql
\ir latam/functions/usp_rospbu_attachment_list_by_provider.sql
\ir latam/functions/usp_rospbu_attachment_set_storage.sql
\ir latam/functions/usp_rospbu_attachment_storage_context.sql
\ir latam/functions/usp_rospbu_sync_invoice_apply.sql
\ir latam/functions/usp_rospbu_integration_invoices_without_attachment.sql
\ir latam/functions/usp_rospbu_invoice_audit_list.sql
\ir latam/functions/usp_gpp_ccpp_list.sql
\ir latam/functions/usp_gpp_ccpp_save.sql
\ir latam/functions/usp_gpp_invoice_update_fields.sql
\ir latam/functions/usp_invoice_sjo_fields_save.sql
\ir latam/functions/usp_sjo_invoice_update_fields.sql
\ir latam/functions/usp_rospbu_invoice_update_fields.sql

\ir latam/functions/usp_team_list.sql
\ir latam/functions/usp_app_settings_get.sql
\ir latam/functions/usp_app_settings_save.sql
\ir latam/functions/usp_team_member_list.sql
\ir latam/functions/usp_app_member_list.sql
\ir latam/functions/usp_team_member_add.sql
\ir latam/functions/usp_team_member_remove.sql

\ir latam/functions/usp_master_data_entities.sql
\ir latam/functions/usp_master_data_list.sql
\ir latam/functions/usp_master_data_options.sql
\ir latam/functions/usp_master_data_save.sql

\ir latam/functions/usp_lookup_get_all.sql

\ir latam/functions/usp_integration_list.sql
\ir latam/functions/usp_integration_get.sql
\ir latam/functions/usp_integration_save.sql
\ir latam/functions/usp_integration_set_secret.sql
\ir latam/functions/usp_integration_get_secret.sql
\ir latam/functions/usp_integration_delete.sql
\ir latam/functions/usp_integration_audit_add.sql
\ir latam/functions/usp_integration_set_next_run.sql
\ir latam/functions/usp_integration_due_list.sql
\ir latam/functions/usp_integration_summary.sql
\ir latam/functions/usp_integration_profile_reset_cursor.sql
\ir latam/functions/usp_integration_purge_history.sql
\ir latam/functions/usp_sync_job_enqueue.sql
\ir latam/functions/usp_sync_job_claim.sql
\ir latam/functions/usp_sync_job_heartbeat.sql
\ir latam/functions/usp_sync_page_apply.sql
\ir latam/functions/usp_sync_job_finish.sql
\ir latam/functions/usp_sync_job_release.sql
\ir latam/functions/usp_sync_job_cancel.sql
\ir latam/functions/usp_sync_job_recover_stale.sql
\ir latam/functions/usp_sync_job_list.sql
\ir latam/functions/usp_sync_job_get.sql
\ir latam/functions/usp_sync_error_add.sql
\ir latam/functions/usp_sync_error_list.sql

-- ---- Mailbox inbox ----
\ir latam/functions/usp_mailbox_email_upsert.sql
\ir latam/functions/usp_mailbox_get_active.sql
\ir latam/functions/usp_mailbox_attachment_add.sql
\ir latam/functions/usp_mailbox_attachments_done.sql
\ir latam/functions/usp_mailbox_set_cursor.sql
\ir latam/functions/usp_mailbox_list.sql
\ir latam/functions/usp_mailbox_get_by_id.sql
\ir latam/functions/usp_mailbox_save.sql
\ir latam/functions/usp_mailbox_delete.sql
\ir latam/functions/usp_mailbox_email_list.sql
\ir latam/functions/usp_mailbox_email_get_by_id.sql
\ir latam/functions/usp_mailbox_email_set_status.sql
\ir latam/functions/usp_mailbox_attachment_list.sql
\ir latam/functions/usp_mailbox_attachment_get_by_id.sql
\ir latam/functions/usp_mailbox_list_for_application.sql

-- ---- Workflow configuration and status engine (phase 1) ----
\ir latam/functions/usp_workflow_settings_get.sql
\ir latam/functions/usp_application_team_list.sql
\ir latam/functions/usp_application_team_save.sql
\ir latam/functions/usp_application_process_list.sql
\ir latam/functions/usp_application_process_save.sql
\ir latam/functions/usp_workflow_role_list.sql
\ir latam/functions/usp_workflow_role_save.sql
\ir latam/functions/usp_workflow_state_list.sql
\ir latam/functions/usp_workflow_state_save.sql
\ir latam/functions/usp_workflow_transition_list.sql
\ir latam/functions/usp_workflow_transition_save.sql
\ir latam/functions/usp_field_access_rule_list.sql
\ir latam/functions/usp_field_access_rule_save.sql
\ir latam/functions/usp_workflow_config_set_active.sql
\ir latam/functions/usp_workflow_config_audit_list.sql
\ir latam/functions/usp_invoice_assignee_set.sql
\ir latam/functions/usp_workflow_options_get.sql
\ir latam/functions/usp_invoice_transition.sql
\ir latam/functions/usp_field_access_get.sql
\ir latam/functions/usp_invoice_status_history_list.sql

-- ---- Workflow reference data (insert-only; skipped for an application that does not exist yet) ----
\ir seed/workflow_reference_gp.sql
\ir seed/workflow_reference_sjo.sql
\ir seed/workflow_reference_rospbu.sql
\ir seed/field_access_reference_gp.sql
\ir seed/field_access_visibility_gp.sql
\ir seed/field_access_reference_sjo.sql
\ir seed/field_access_visibility_sjo.sql
\ir seed/field_access_reference_rospbu.sql
\ir seed/field_access_visibility_rospbu.sql
\ir seed/picklist_reference.sql
\ir latam/triggers/trg_workflow_config_audit.sql

-- ---- Reports tab, invoice list views, invoice audit (copied from feature/database-devops-pgschema) ----
\ir latam/types/udt_report_result.sql
\ir latam/types/udt_report_list_result.sql
\ir latam/types/udt_report_field_result.sql
\ir latam/types/udt_report_run_result.sql
\ir latam/types/udt_report_range_result.sql
\ir latam/types/udt_report_folder_result.sql
\ir latam/types/udt_report_entry_result.sql
\ir latam/types/udt_report_options_result.sql
\ir latam/types/udt_report_setting_result.sql
\ir latam/types/udt_invoice_view_result.sql
\ir latam/functions/ufn_report_folder_access.sql
\ir latam/functions/ufn_report_folder_check.sql
\ir latam/functions/ufn_report_user_groups.sql
\ir latam/functions/ufn_report_row.sql
\ir latam/functions/ufn_report_catalog.sql
\ir latam/functions/ufn_report_setting.sql
\ir latam/functions/ufn_report_user_week_start.sql
\ir latam/functions/ufn_report_period_start.sql
\ir latam/functions/ufn_report_period_add.sql
\ir latam/functions/ufn_report_fiscal_label.sql
\ir latam/functions/ufn_report_range.sql
\ir latam/functions/ufn_report_condition.sql
\ir latam/functions/ufn_report_logic.sql
\ir latam/functions/ufn_report_apply_overrides.sql
\ir latam/functions/ufn_report_build.sql
\ir latam/functions/ufn_invoice_view_default.sql
\ir latam/functions/ufn_invoice_view_row.sql
\ir latam/functions/ufn_invoice_view_check.sql
\ir latam/functions/usp_report_list.sql
\ir latam/functions/usp_report_get.sql
\ir latam/functions/usp_report_create.sql
\ir latam/functions/usp_report_subscribe.sql
\ir latam/functions/usp_report_update.sql
\ir latam/functions/usp_report_delete.sql
\ir latam/functions/usp_report_field_list.sql
\ir latam/functions/usp_report_run.sql
\ir latam/functions/usp_report_range_list.sql
\ir latam/functions/usp_report_options.sql
\ir latam/functions/usp_report_setting_list.sql
\ir latam/functions/usp_report_setting_save.sql
\ir latam/functions/usp_report_folder_list.sql
\ir latam/functions/usp_report_folder_save.sql
\ir latam/functions/usp_report_folder_delete.sql
\ir latam/functions/usp_report_entry_list.sql
\ir seed/report_reference.sql
\ir latam/functions/usp_invoice_view_list.sql
\ir latam/functions/usp_invoice_view_create.sql
\ir latam/functions/usp_invoice_view_update.sql
\ir latam/functions/usp_invoice_view_delete.sql
\ir latam/functions/usp_invoice_view_run.sql





-- ---- Companion fill triggers on the sheet tables, then fill companions for rows loaded before ----
\ir latam/triggers/trg_latam_companions.sql
SELECT latam.ufn_invoice_companion_backfill();

COMMIT;

\echo 'Schema is up to date.'
