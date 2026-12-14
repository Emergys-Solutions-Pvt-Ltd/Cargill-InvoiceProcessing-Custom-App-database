-- =====================================================================
-- latam_v3.usp_field_access_rule_save - create or update a field access rule
-- Request:  p_app, p_rule jsonb (latam_v3.udt_field_access_rule_input; id NULL = create; role_id / state_id NULL = any;
--           keys left out keep their value on update; condition: see tables/57_field_access_rules.sql, JSON null
--           clears it; source defaults to admin; is_provisional defaults to false), p_user_id
-- Response: latam_v3.udt_field_access_rule_result
-- Errors:   CA400 missing field key / invalid access / invalid source / invalid condition / role or status not of this application,
--           CA404 application / rule not found, CA409 same screen + field + role + status + condition already has a rule
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_field_access_rule_save(p_app text, p_rule jsonb, p_user_id uuid)
RETURNS latam_v3.udt_field_access_rule_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app   latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_base  latam_v3.udt_field_access_rule_input;
    v_in    latam_v3.udt_field_access_rule_input;
    v_id    uuid := nullif(p_rule ->> 'id', '')::uuid;
    v_res   latam_v3.udt_field_access_rule_result;
    v_msg   text;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    IF v_id IS NOT NULL THEN
        SELECT id, screen, field_key, role_id, state_id, access, source_ref, is_active, condition, source, source_note, is_provisional
          INTO v_base
        FROM latam_v3.app_field_access_rules WHERE id = v_id AND application_id = v_app.id;
        IF v_base.id IS NULL THEN
            RAISE EXCEPTION 'Field access rule not found.' USING ERRCODE = 'CA404';
        END IF;
    END IF;
    v_in := jsonb_populate_record(v_base, coalesce(p_rule, '{}'::jsonb));
    v_in.screen := coalesce(nullif(btrim(v_in.screen), ''), 'invoice_details');
    v_in.field_key := nullif(btrim(v_in.field_key), '');
    v_in.access := upper(v_in.access);
    v_in.source := lower(coalesce(nullif(btrim(v_in.source), ''), 'admin'));
    IF jsonb_typeof(v_in.condition) = 'null' OR v_in.condition = '{}'::jsonb THEN
        v_in.condition := NULL;
    END IF;

    IF v_in.field_key IS NULL THEN
        RAISE EXCEPTION 'Field key is required.' USING ERRCODE = 'CA400';
    END IF;
    IF coalesce(v_in.access, '') NOT IN ('EDITABLE', 'READ_ONLY', 'HIDDEN', 'REQUIRED') THEN
        RAISE EXCEPTION 'Access must be EDITABLE, READ_ONLY, HIDDEN or REQUIRED.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.source NOT IN ('page_logic', 'layout', 'admin') THEN
        RAISE EXCEPTION 'Source must be page_logic, layout or admin.' USING ERRCODE = 'CA400';
    END IF;
    v_msg := latam_v3.ufn_field_access_condition_check(v_app.id, v_in.condition);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION '%', v_msg USING ERRCODE = 'CA400';
    END IF;
    IF v_in.role_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_roles WHERE id = v_in.role_id AND application_id = v_app.id) THEN
        RAISE EXCEPTION 'Unknown role.' USING ERRCODE = 'CA400';
    END IF;
    IF v_in.state_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states WHERE id = v_in.state_id AND application_id = v_app.id AND kind = 'STATUS') THEN
        RAISE EXCEPTION 'Unknown status.' USING ERRCODE = 'CA400';
    END IF;

    BEGIN
        IF v_id IS NULL THEN
            INSERT INTO latam_v3.app_field_access_rules (application_id, screen, field_key, role_id, state_id, access, source_ref, is_active,
                                                condition, source, source_note, is_provisional, created_by, updated_by)
            VALUES (v_app.id, v_in.screen, v_in.field_key, v_in.role_id, v_in.state_id, v_in.access, v_in.source_ref,
                    coalesce(v_in.is_active, true), v_in.condition, v_in.source, v_in.source_note,
                    coalesce(v_in.is_provisional, false), p_user_id, p_user_id)
            RETURNING id INTO v_id;
        ELSE
            UPDATE latam_v3.app_field_access_rules
               SET screen = v_in.screen, field_key = v_in.field_key, role_id = v_in.role_id, state_id = v_in.state_id,
                   access = v_in.access, source_ref = v_in.source_ref, is_active = coalesce(v_in.is_active, true),
                   condition = v_in.condition, source = v_in.source, source_note = v_in.source_note,
                   is_provisional = coalesce(v_in.is_provisional, false),
                   updated_by = p_user_id, updated_at = now()
             WHERE id = v_id;
        END IF;
    EXCEPTION WHEN unique_violation THEN
        RAISE EXCEPTION 'This field already has a rule for the same role, status and condition.' USING ERRCODE = 'CA409';
    END;

    SELECT id, screen, field_key, role_id, role_code, state_id, status_code, access, source_ref, is_active,
           condition, source, source_note, is_provisional INTO v_res
    FROM latam_v3.vw_field_access_rules WHERE id = v_id;
    RETURN v_res;
END;
$$;
