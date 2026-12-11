-- =====================================================================
-- app.usp_field_access_rule_save - create or update a field access rule
-- Request:  p_app, p_rule jsonb (app.udt_field_access_rule_input; id NULL = create; role_id / state_id NULL = any;
--           keys left out keep their value on update), p_user_id
-- Response: app.udt_field_access_rule_result
-- Errors:   CA400 missing field key / invalid access / role or status not of this application,
--           CA404 application / rule not found, CA409 same screen + field + role + status already has a rule
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_field_access_rule_save(p_app text, p_rule jsonb, p_user_id uuid)
RETURNS app.udt_field_access_rule_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   app.applications := app.ufn_workflow_app_resolve(p_app);
    v_base  app.udt_field_access_rule_input;
    v_in    app.udt_field_access_rule_input;
    v_id    uuid := nullif(p_rule ->> 'id', '')::uuid;
    v_res   app.udt_field_access_rule_result;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, screen, field_key, role_id, state_id, access, source_ref, is_active INTO v_base
        FROM app.field_access_rules WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Field access rule not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_rule, '{}'::jsonb));
    v_in.screen := coalesce(nullif(btrim(v_in.screen), ''), 'invoice_details');
    v_in.field_key := nullif(btrim(v_in.field_key), '');
    v_in.access := upper(v_in.access);

    IF v_in.field_key IS NULL THEN
        RAISE EXCEPTION 'Field key is required.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(v_in.access, '') NOT IN ('EDITABLE', 'READ_ONLY', 'HIDDEN') THEN
        RAISE EXCEPTION 'Access must be EDITABLE, READ_ONLY or HIDDEN.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.role_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM app.workflow_roles WHERE id = v_in.role_id AND application_id = v_app.id) THEN
        RAISE EXCEPTION 'Unknown role.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.state_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM app.workflow_states WHERE id = v_in.state_id AND application_id = v_app.id AND kind = 'STATUS') THEN
        RAISE EXCEPTION 'Unknown status.' USING ERRCODE = 'CA400';
    END IF;

    BEGIN
        IF v_id IS NULL THEN
            INSERT INTO app.field_access_rules (application_id, screen, field_key, role_id, state_id, access, source_ref, is_active, created_by, updated_by)
            VALUES (v_app.id, v_in.screen, v_in.field_key, v_in.role_id, v_in.state_id, v_in.access, v_in.source_ref,
                    coalesce(v_in.is_active, true), p_user_id, p_user_id)
            RETURNING id INTO v_id;
        ELSE
            UPDATE app.field_access_rules
               SET screen = v_in.screen, field_key = v_in.field_key, role_id = v_in.role_id, state_id = v_in.state_id,
                   access = v_in.access, source_ref = v_in.source_ref, is_active = coalesce(v_in.is_active, true),
                   updated_by = p_user_id, updated_at = now()
             WHERE id = v_id;
        END IF;
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'This field already has a rule for the same role and status.' USING ERRCODE = 'CA409';
    END;

    SELECT id, screen, field_key, role_id, role_code, state_id, status_code, access, source_ref, is_active INTO v_res
    FROM app.vw_field_access_rules WHERE id = v_id;
    RETURN v_res;
END;
$$;
