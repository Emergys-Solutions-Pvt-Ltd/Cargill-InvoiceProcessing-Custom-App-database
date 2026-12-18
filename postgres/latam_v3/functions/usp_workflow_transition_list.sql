-- =====================================================================
-- latam_v3.usp_workflow_transition_list - one page of an application's transitions
-- Request:  p_app, p_filter jsonb (optional keys: actor_role_id, from_state_id, to_state_id, process_id,
--           include_inactive boolean, search = text in source_ref / notes / status codes), p_page (1-based,
--           clamped), p_page_size (1-200)
-- Response: SETOF latam_v3.udt_workflow_transition_list_result (transition = latam_v3.udt_workflow_transition_result as JSON)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_transition_list(p_app text, p_filter jsonb DEFAULT '{}'::jsonb,
                                                            p_page integer DEFAULT 1, p_page_size integer DEFAULT 50)
RETURNS SETOF latam_v3.udt_workflow_transition_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app   uuid := (latam_v3.ufn_workflow_app_resolve(p_app)).id;
    v_f     jsonb := coalesce(p_filter, '{}'::jsonb);
    v_size  integer := least(greatest(coalesce(p_page_size, 50), 1), 200);
BEGIN
    RETURN QUERY
    WITH matches AS (
        SELECT v.*, count(*) OVER () AS total,
               row_number() OVER (ORDER BY v.actor_role_code, v.from_status NULLS FIRST, v.sort_order, v.to_status, v.id) AS rn
        FROM latam_v3.vw_workflow_transitions v
        WHERE v.application_id = v_app
          AND (coalesce((v_f ->> 'include_inactive')::boolean, false) OR v.is_active)
          AND (v_f ->> 'actor_role_id' IS NULL OR v.actor_role_id = (v_f ->> 'actor_role_id')::uuid)
          AND (v_f ->> 'from_state_id' IS NULL OR v.from_state_id = (v_f ->> 'from_state_id')::uuid)
          AND (v_f ->> 'to_state_id'   IS NULL OR v.to_state_id   = (v_f ->> 'to_state_id')::uuid)
          AND (v_f ->> 'process_id'    IS NULL OR v.process_id    = (v_f ->> 'process_id')::uuid)
          AND (nullif(v_f ->> 'search', '') IS NULL
               OR concat_ws(' ', v.source_ref, v.notes, v.from_status, v.to_status, v.actor_role_code) ILIKE '%' || (v_f ->> 'search') || '%')
    ), paging AS (
        SELECT greatest(1, ceil(coalesce(max(total), 0)::numeric / v_size))::integer AS pages FROM matches
    ), pg AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page FROM paging
    )
    SELECT to_jsonb(ROW(m.id, m.actor_role_id, m.actor_role_code, m.from_state_id, m.from_status, m.process_id, m.process_name,
                        m.path, m.country_id, m.owner_team_id, m.owner_team_name, m.action_kind, m.to_state_id, m.to_status,
                        m.to_stage_id, m.to_stage, m.guard_codes, m.next_owner_team_id, m.next_owner_team_name,
                        m.requires_assignee_role_id, m.clears_assignee_role_ids, m.set_flags, m.sort_order, m.source_ref,
                        m.notes, m.is_active, m.reopens_closed)::latam_v3.udt_workflow_transition_result),
           m.total::integer, pg.pages, pg.page, v_size
    FROM matches m CROSS JOIN pg
    WHERE m.rn BETWEEN (pg.page - 1) * v_size + 1 AND pg.page * v_size
    ORDER BY m.rn;
END;
$$;
