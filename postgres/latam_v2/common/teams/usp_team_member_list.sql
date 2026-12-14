-- =====================================================================
-- "LATAM_V2".usp_team_member_list - Admin Configuration members grid (port of app.usp_team_member_list)
-- Member = active team_user_mapping row of the app for a non-deleted application_user:
--   id = team_user_id, name = user_name, email = user_email, alias = application_user.alias, team = team_name
-- Request:  p_module_id, p_team ('ALL' or team name), p_search (name / email / alias contains),
--           p_page, p_page_size (1..100)
-- Response: SETOF "LATAM_V2".udt_team_member_list_result, newest first (was: by uuid desc)
-- Errors:   CA400 bad page size
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_team_member_list(
    p_module_id uuid,
    p_team      text    DEFAULT 'ALL',
    p_search    text    DEFAULT NULL,
    p_page      integer DEFAULT 1,
    p_page_size integer DEFAULT 5
)
RETURNS SETOF "LATAM_V2".udt_team_member_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pattern text := "LATAM_V2".ufn_like_contains(p_search);
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 100.' USING ERRCODE = 'CA400';
    END IF;

    RETURN QUERY
    WITH matches AS (
        SELECT m.team_user_id AS id, u.user_name AS name, u.user_email AS email, u.alias, t.team_name AS team,
               row_number() OVER (ORDER BY m.app_created_at DESC NULLS LAST, m.team_user_id DESC) AS rn,
               count(*) OVER ()::integer AS total
        FROM "LATAM_V2".team_user_mapping m
        JOIN "LATAM_V2".application_user u    ON u.user_id = m.user_id AND u.app_deleted_at IS NULL
        JOIN "LATAM_V2".team_master t ON t.team_id = m.team_id AND t.app_deleted_at IS NULL
        WHERE m.app_id = p_module_id AND m.app_deleted_at IS NULL
          AND (coalesce(p_team, 'ALL') = 'ALL' OR t.team_name = p_team)
          AND (v_pattern IS NULL OR u.user_name ILIKE v_pattern OR u.user_email ILIKE v_pattern OR u.alias ILIKE v_pattern)
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(max(total)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT m.id, m.name::varchar(255), m.email::varchar(255), m.alias::varchar(255), m.team::varchar(255),
           m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
