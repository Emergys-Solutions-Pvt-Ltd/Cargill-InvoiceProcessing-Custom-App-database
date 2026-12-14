-- =====================================================================
-- Common part: users / auth, apps / modules, app settings, teams, lookups, master data.
-- (files in dependency order: result types, then views / helpers, then functions)
-- =====================================================================
-- result types
\ir auth/udt_user_result.sql
\ir auth/udt_user_list_result.sql
\ir auth/udt_user_login_result.sql
\ir auth/udt_user_preferences_result.sql
\ir apps/udt_application_result.sql
\ir apps/udt_app_module_result.sql
\ir settings/udt_app_settings_result.sql
\ir teams/udt_team_member_result.sql
\ir teams/udt_team_member_list_result.sql
\ir lookups/udt_lookup_value_result.sql
\ir lookups/udt_vendor_result.sql
\ir lookups/udt_lookups_result.sql
\ir master-data/udt_master_data_entity_result.sql
\ir master-data/udt_master_data_result.sql
\ir master-data/udt_master_data_list_result.sql
\ir master-data/udt_master_data_option_result.sql
-- users / auth
\ir auth/vw_user_summary.sql
\ir auth/ufn_user_preferences.sql
\ir auth/ufn_user_default_views_encode.sql
\ir auth/ufn_user_default_views_remove.sql
\ir auth/ufn_user_app_codes_check.sql
\ir auth/ufn_user_team_set.sql
\ir auth/usp_user_get_by_id.sql
\ir auth/usp_user_get_for_login.sql
\ir auth/usp_user_touch_last_login.sql
\ir auth/usp_user_list.sql
\ir auth/usp_user_preferences_get.sql
\ir auth/usp_user_preferences_update.sql
\ir auth/usp_user_create.sql
\ir auth/usp_user_update.sql
\ir auth/usp_user_delete.sql
-- apps / modules
\ir apps/usp_application_list.sql
\ir apps/usp_app_module_list.sql
\ir apps/usp_app_module_get_by_slug.sql
-- app settings
\ir settings/usp_app_settings_get.sql
\ir settings/usp_app_settings_save.sql
-- teams
\ir teams/usp_team_list.sql
\ir teams/usp_team_member_list.sql
\ir teams/usp_team_member_add.sql
\ir teams/usp_team_member_remove.sql
-- lookups
\ir lookups/ufn_invoice_picklist_id.sql
\ir lookups/ufn_status_field.sql
\ir lookups/usp_lookup_get_all.sql
-- master data
\ir master-data/ufn_master_data_entity_defs.sql
\ir master-data/ufn_master_data_rows.sql
\ir master-data/usp_master_data_entities.sql
\ir master-data/usp_master_data_list.sql
\ir master-data/usp_master_data_options.sql
\ir master-data/usp_master_data_save.sql
