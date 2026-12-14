-- =====================================================================
-- latam_v3.usp_workflow_role_save - create or update a workflow role
-- Request:  p_app, p_role jsonb (latam_v3.udt_workflow_role_input; id NULL = create; keys left out keep their
--           value on update), p_user_id
-- Response: latam_v3.udt_workflow_role_result
-- Errors:   CA400 missing code / name, invalid kind, team or assignee source missing / not allowed for the kind
--           CA404 application / role not found, CA409 code already used in the application
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_role_save(p_app text, p_role jsonb, p_user_id uuid)
RETURNS latam_v3.udt_workflow_role_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_base  latam_v3.udt_workflow_role_input;
    v_in    latam_v3.udt_workflow_role_input;
    v_id    uuid := nullif(p_role ->> 'id', '')::uuid;
    v_res   latam_v3.udt_workflow_role_result;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, code, name, role_kind, team_id, assignee_source, precedence, inherits_owner_team_rules, is_active INTO v_base
        FROM latam_v3.app_workflow_roles WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Role not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_role, '{}'::jsonb));
    v_in.code := upper(nullif(btrim(v_in.code), ''));
    v_in.name := nullif(btrim(v_in.name), '');

    IF v_in.code IS NULL OR v_in.name IS NULL THEN
        RAISE EXCEPTION 'Role code and name are required.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(v_in.role_kind, '') NOT IN ('TEAM', 'ASSIGNEE', 'SUPER_USER', 'ANY_USER', 'SYSTEM') THEN
        RAISE EXCEPTION 'Role kind must be TEAM, ASSIGNEE, SUPER_USER, ANY_USER or SYSTEM.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.role_kind IN ('TEAM', 'SUPER_USER') THEN
        IF v_in.team_id IS NULL OR NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = v_in.team_id) THEN
            RAISE EXCEPTION 'Choose the team of this role.' USING ERRCODE = 'CA400';
        END IF;
    ELSE
        v_in.team_id := NULL;
    END IF;
    IF v_in.role_kind = 'ASSIGNEE' THEN
        IF coalesce(v_in.assignee_source, '') NOT IN ('ASSIGNED_USER', 'INVOICE_ASSIGNEE') THEN
            RAISE EXCEPTION 'Assignee source must be ASSIGNED_USER or INVOICE_ASSIGNEE.' USING ERRCODE = 'CA400';
        END IF;
    ELSE
        v_in.assignee_source := NULL;
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE application_id = v_app.id AND lower(code) = lower(v_in.code) AND id IS DISTINCT FROM v_id) THEN
        RAISE EXCEPTION 'Role code % is already used.', v_in.code USING ERRCODE = 'CA409';
    END IF;

    IF v_id IS NULL THEN
        INSERT INTO latam_v3.app_workflow_roles (application_id, code, name, role_kind, team_id, assignee_source, precedence,
                                        inherits_owner_team_rules, is_active, created_by, updated_by)
        VALUES (v_app.id, v_in.code, v_in.name, v_in.role_kind, v_in.team_id, v_in.assignee_source, coalesce(v_in.precedence, 100),
                coalesce(v_in.inherits_owner_team_rules, false), coalesce(v_in.is_active, true), p_user_id, p_user_id)
        RETURNING id INTO v_id;
    ELSE
        UPDATE latam_v3.app_workflow_roles
           SET code = v_in.code, name = v_in.name, role_kind = v_in.role_kind, team_id = v_in.team_id,
               assignee_source = v_in.assignee_source, precedence = coalesce(v_in.precedence, 100),
               inherits_owner_team_rules = coalesce(v_in.inherits_owner_team_rules, false),
               is_active = coalesce(v_in.is_active, true), updated_by = p_user_id, updated_at = now()
         WHERE id = v_id;
    END IF;

    SELECT * INTO v_res FROM latam_v3.usp_workflow_role_list(v_app.code, true) r WHERE r.id = v_id;
    RETURN v_res;
END;
$$;
