-- =====================================================================
-- latam_v3.usp_app_member_list - members of an application module with their team and workflow roles (H-OR-DB-002)
-- Request:  p_module_id, p_team_id (NULL = all teams), p_role_code (NULL = any; a workflow role code such as INDEXING,
--           case-insensitive), p_search (name, email or alias contains, case-insensitive), p_page (1-based, clamped),
--           p_page_size (1-100)
-- Response: SETOF latam_v3.udt_app_member_list_result (one row per member team link, paging columns on every row),
--           ordered by name, then team
-- Errors:   CA400 invalid page size, CA404 unknown module
-- Add a team link: latam_v3.usp_team_member_add (same e-mail, another team); remove one: latam_v3.usp_team_member_remove (link ids).
-- Roles are not stored per user: a member holds the TEAM / SUPER_USER roles of its teams.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_app_member_list(
    p_module_id     uuid,
    p_team_id       uuid    DEFAULT NULL,
    p_role_code     text    DEFAULT NULL,
    p_search        text    DEFAULT NULL,
    p_page          integer DEFAULT 1,
    p_page_size     integer DEFAULT 20
)
RETURNS SETOF latam_v3.udt_app_member_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pattern text := latam_v3.ufn_like_contains(p_search);
    v_app_id  uuid;
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 100.' USING ERRCODE = 'CA400';
    END IF;
    SELECT application_id INTO v_app_id FROM latam_v3.app_modules WHERE id = p_module_id;
    IF v_app_id IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN QUERY
    WITH links AS (
        SELECT tm.id, tm.user_id, tm.name, tm.email, tm.alias, tm.team_id, t.name AS team, tm.created_at,
               coalesce(r.codes, '{}') AS role_codes, coalesce(r.names, '{}') AS role_names
        FROM latam_v3.app_team_members tm
        JOIN latam_v3.app_teams t ON t.id = tm.team_id
        LEFT JOIN LATERAL (
            SELECT array_agg(wr.code ORDER BY wr.precedence, wr.code)::varchar[] AS codes,
                   array_agg(wr.name ORDER BY wr.precedence, wr.code)::varchar[] AS names
            FROM latam_v3.app_workflow_roles wr
            WHERE wr.application_id = v_app_id AND wr.team_id = tm.team_id
              AND wr.role_kind IN ('TEAM', 'SUPER_USER') AND wr.is_active
        ) r ON true
        WHERE tm.module_id = p_module_id
          AND (p_team_id IS NULL OR tm.team_id = p_team_id)
          AND (v_pattern IS NULL OR tm.name ILIKE v_pattern OR tm.email ILIKE v_pattern OR tm.alias ILIKE v_pattern)
    ),
    matches AS (
        SELECT l.*,
               row_number() OVER (ORDER BY lower(l.name), lower(l.team), l.id) AS rn,
               count(*) OVER ()::integer                                       AS total
        FROM links l
        WHERE nullif(btrim(p_role_code), '') IS NULL
           OR EXISTS (SELECT 1 FROM unnest(l.role_codes) c WHERE lower(c) = lower(btrim(p_role_code)))
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(coalesce(max(total), 0)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT m.id, m.user_id, m.name, m.email, m.alias, m.team_id, m.team::varchar(150), m.role_codes, m.role_names, m.created_at,
           m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
