-- =====================================================================
-- latam_v3.ufn_workflow_app_resolve - the active application for p_app: an application code (case-insensitive,
-- e.g. GP, sjo, rospbu) or the slug of an active module of an active application (exact, e.g. gp-tool)
-- Errors: CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_app_resolve(p_app text)
RETURNS latam_v3.app_applications
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app latam_v3.app_applications;
BEGIN
    SELECT a.* INTO v_app FROM latam_v3.app_applications a WHERE lower(a.code) = lower(btrim(p_app)) AND a.is_active;
    IF v_app.id IS NULL THEN
        SELECT a.* INTO v_app
        FROM latam_v3.app_modules m JOIN latam_v3.app_applications a ON a.id = m.application_id
        WHERE m.slug = btrim(p_app) AND m.is_active AND a.is_active;
    END IF;
    IF v_app.id IS NULL OR v_app.db_schema IS NULL THEN
        RAISE EXCEPTION 'Application not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN v_app;
END;
$$;
