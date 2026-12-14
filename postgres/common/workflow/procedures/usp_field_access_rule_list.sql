-- =====================================================================
-- latam_v3.usp_field_access_rule_list - one page of an application's field access rules
-- Request:  p_app, p_filter jsonb (optional keys: screen, field_key, role_id, state_id, source, is_provisional,
--           include_inactive),
--           p_page (1-based, clamped), p_page_size (1-500)
-- Response: SETOF latam_v3.udt_field_access_rule_list_result (rule = latam_v3.udt_field_access_rule_result as JSON)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_field_access_rule_list(p_app text, p_filter jsonb DEFAULT '{}'::jsonb,
                                                          p_page integer DEFAULT 1, p_page_size integer DEFAULT 100)
RETURNS SETOF latam_v3.udt_field_access_rule_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app   uuid := (latam_v3.ufn_workflow_app_resolve(p_app)).id;
    v_f     jsonb := coalesce(p_filter, '{}'::jsonb);
    v_size  integer := least(greatest(coalesce(p_page_size, 100), 1), 500);
BEGIN
    RETURN QUERY
    WITH matches AS (
        SELECT v.*, count(*) OVER () AS total,
               row_number() OVER (ORDER BY v.screen, v.field_key, v.role_code NULLS FIRST, v.status_code NULLS FIRST,
                                                  v.condition::text NULLS FIRST, v.id) AS rn
        FROM latam_v3.vw_field_access_rules v
        WHERE v.application_id = v_app
          AND (coalesce((v_f ->> 'include_inactive')::boolean, false) OR v.is_active)
          AND (v_f ->> 'screen'    IS NULL OR lower(v.screen) = lower(v_f ->> 'screen'))
          AND (v_f ->> 'field_key' IS NULL OR lower(v.field_key) = lower(v_f ->> 'field_key'))
          AND (v_f ->> 'role_id'   IS NULL OR v.role_id  = (v_f ->> 'role_id')::uuid)
          AND (v_f ->> 'state_id'  IS NULL OR v.state_id = (v_f ->> 'state_id')::uuid)
          AND (v_f ->> 'source'    IS NULL OR lower(v.source) = lower(v_f ->> 'source'))
          AND (v_f ->> 'is_provisional' IS NULL OR v.is_provisional = (v_f ->> 'is_provisional')::boolean)
    ), paging AS (
        SELECT greatest(1, ceil(coalesce(max(total), 0)::numeric / v_size))::integer AS pages FROM matches
    ), pg AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page FROM paging
    )
    SELECT to_jsonb(ROW(m.id, m.screen, m.field_key, m.role_id, m.role_code, m.state_id, m.status_code, m.access,
                        m.source_ref, m.is_active, m.condition, m.source, m.source_note,
                        m.is_provisional)::latam_v3.udt_field_access_rule_result),
           m.total::integer, pg.pages, pg.page, v_size
    FROM matches m CROSS JOIN pg
    WHERE m.rn BETWEEN (pg.page - 1) * v_size + 1 AND pg.page * v_size
    ORDER BY m.rn;
END;
$$;
