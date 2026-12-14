-- =====================================================================
-- "LATAM_V2".usp_app_settings_get - settings of an app module (port of app.usp_app_settings_get)
-- Stored in application_config rows (app_id = p_module_id) with config_key 'enable_notifications' ('true'/'false')
-- and 'max_invoices_limit' (integer text). Missing, inactive, deleted or unreadable values -> old defaults
-- (true, 100). updated_at = latest app_created_at of the two rows (application_config has no updated_at column).
-- Request:  p_module_id (application_master.app_id)
-- Response: "LATAM_V2".udt_app_settings_result
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_app_settings_get(p_module_id uuid)
RETURNS "LATAM_V2".udt_app_settings_result
LANGUAGE sql
STABLE
AS $$
    SELECT p_module_id,
           coalesce((SELECT CASE WHEN lower(btrim(c.config_value)) IN ('true', 't', '1', 'yes', 'y', 'on') THEN true
                                 WHEN lower(btrim(c.config_value)) IN ('false', 'f', '0', 'no', 'n', 'off') THEN false END
                     FROM "LATAM_V2".application_config c
                     WHERE c.app_id = p_module_id AND c.config_key = 'enable_notifications'
                       AND c.is_active AND c.app_deleted_at IS NULL), true),
           coalesce((SELECT CASE WHEN btrim(c.config_value) ~ '^[0-9]{1,9}$' THEN btrim(c.config_value)::integer END
                     FROM "LATAM_V2".application_config c
                     WHERE c.app_id = p_module_id AND c.config_key = 'max_invoices_limit'
                       AND c.is_active AND c.app_deleted_at IS NULL), 100),
           (SELECT max(c.app_created_at) FROM "LATAM_V2".application_config c
            WHERE c.app_id = p_module_id AND c.config_key IN ('enable_notifications', 'max_invoices_limit')
              AND c.is_active AND c.app_deleted_at IS NULL)::timestamp(0) with time zone;
$$;
