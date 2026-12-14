-- =====================================================================
-- latam_v3.ufn_workflow_config_audit - trigger function on the workflow configuration tables
-- Writes latam_v3.app_workflow_config_audit (actor from SET LOCAL app.user_id) and increases the application's
-- latam_v3.app_workflow_settings.access_version. Attached by common/workflow/triggers/trg_workflow_config_audit.sql
-- (re-created on every deploy, because the deploy drops ufn_* functions with CASCADE).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_config_audit()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_old   jsonb := CASE WHEN TG_OP IN ('UPDATE', 'DELETE') THEN to_jsonb(OLD) END;
    v_new   jsonb := CASE WHEN TG_OP IN ('INSERT', 'UPDATE') THEN to_jsonb(NEW) END;
    v_app   uuid  := (coalesce(v_new, v_old) ->> 'application_id')::uuid;
BEGIN
    IF TG_OP = 'UPDATE' AND v_old = v_new THEN
        RETURN NULL;
    END IF;
    INSERT INTO latam_v3.app_workflow_config_audit (application_id, table_name, row_id, action, old_row, new_row, actor_user_id)
    VALUES (v_app, TG_TABLE_NAME, (coalesce(v_new, v_old) ->> 'id')::uuid, left(TG_OP, 1), v_old, v_new,
            nullif(current_setting('app.user_id', true), '')::uuid);
    IF v_app IS NOT NULL THEN
        INSERT INTO latam_v3.app_workflow_settings (application_id) VALUES (v_app) ON CONFLICT (application_id) DO NOTHING;
        UPDATE latam_v3.app_workflow_settings SET access_version = access_version + 1, updated_at = now() WHERE application_id = v_app;
    END IF;
    RETURN NULL;
END;
$$;
