-- =====================================================================
-- "LATAM_V2".usp_app_settings_save - saves the settings of an app module (port of app.usp_app_settings_save)
-- Upserts the application_config rows 'enable_notifications' / 'max_invoices_limit' of the app (both rows are created
-- on the first save with the old defaults true / 100); NULL keeps the current value.
-- p_updated_by: no updated_by column; it is written to app_created_by of rows created here.
-- Request:  p_module_id, p_enable_notifications, p_max_invoices_limit, p_updated_by
-- Response: "LATAM_V2".udt_app_settings_result
-- Errors:   CA400 negative limit; CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_app_settings_save(
    p_module_id            uuid,
    p_enable_notifications boolean DEFAULT NULL,
    p_max_invoices_limit   integer DEFAULT NULL,
    p_updated_by           uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_app_settings_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_current "LATAM_V2".udt_app_settings_result;
    v_actor   text := coalesce(p_updated_by, "LATAM_V2".ufn_current_user_id())::text;
BEGIN
    IF p_max_invoices_limit < 0 THEN
        RAISE EXCEPTION 'MaxInvoicesLimit cannot be negative.' USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master WHERE app_id = p_module_id AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    v_current := "LATAM_V2".usp_app_settings_get(p_module_id);

    INSERT INTO "LATAM_V2".application_config AS t (app_id, config_key, config_value, is_active, app_created_by)
    VALUES (p_module_id, 'enable_notifications',
            coalesce(p_enable_notifications, v_current.enable_notifications)::text, true, coalesce(v_actor, current_user)),
           (p_module_id, 'max_invoices_limit',
            coalesce(p_max_invoices_limit, v_current.max_invoices_limit)::text, true, coalesce(v_actor, current_user))
    ON CONFLICT (app_id, config_key) DO UPDATE
        SET config_value   = excluded.config_value,
            is_active      = true,
            app_deleted_at = NULL,
            app_deleted_by = NULL;

    RETURN "LATAM_V2".usp_app_settings_get(p_module_id);
END;
$$;
