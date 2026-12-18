-- =====================================================================
-- latam_v3.usp_application_team_save - link a team (Settings > Configuration > Teams) to an application, or update the link
-- Request:  p_app, p_team jsonb (latam_v3.udt_application_team_input: id NULL = new link, team_id required;
--           keys left out keep their value on update), p_user_id
-- Response: latam_v3.udt_application_team_result
-- Errors:   CA400 unknown / inactive team or invalid type, CA404 application / link not found,
--           CA409 team already linked to the application
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_application_team_save(p_app text, p_team jsonb, p_user_id uuid)
RETURNS latam_v3.udt_application_team_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_base  latam_v3.udt_application_team_input;
    v_in    latam_v3.udt_application_team_input;
    v_id    uuid := nullif(p_team ->> 'id', '')::uuid;
    v_res   latam_v3.udt_application_team_result;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, team_id, team_type, sort_order, is_active INTO v_base
        FROM latam_v3.app_application_teams WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Team link not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_team, '{}'::jsonb));

    IF v_in.team_id IS NULL OR NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = v_in.team_id AND is_active) THEN
        RAISE EXCEPTION 'Choose an active team.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(v_in.team_type, 'WORK') NOT IN ('WORK', 'APPROVER', 'EXCEPTION', 'SUPER_USER', 'READ_ONLY') THEN
        RAISE EXCEPTION 'Team type must be WORK, APPROVER, EXCEPTION, SUPER_USER or READ_ONLY.' USING ERRCODE = 'CA400';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_application_teams WHERE application_id = v_app.id AND team_id = v_in.team_id AND id IS DISTINCT FROM v_id) THEN
        RAISE EXCEPTION 'This team is already linked to the application.' USING ERRCODE = 'CA409';
    END IF;

    IF v_id IS NULL THEN
        INSERT INTO latam_v3.app_application_teams (application_id, team_id, team_type, sort_order, is_active, created_by, updated_by)
        VALUES (v_app.id, v_in.team_id, coalesce(v_in.team_type, 'WORK'), coalesce(v_in.sort_order, 0), coalesce(v_in.is_active, true), p_user_id, p_user_id)
        RETURNING id INTO v_id;
    ELSE
        UPDATE latam_v3.app_application_teams
           SET team_id = v_in.team_id, team_type = coalesce(v_in.team_type, 'WORK'), sort_order = coalesce(v_in.sort_order, 0),
               is_active = coalesce(v_in.is_active, true), updated_by = p_user_id, updated_at = now()
         WHERE id = v_id;
    END IF;

    SELECT * INTO v_res FROM latam_v3.usp_application_team_list(v_app.code, true) r WHERE r.id = v_id;
    RETURN v_res;
END;
$$;
