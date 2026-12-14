-- =====================================================================
-- "LATAM_V2".usp_user_list - Settings > Users grid (port of app_auth.usp_user_list)
-- Request:  p_search (name or email contains), p_app_code ('ALL' or an application code: GP / sjo / rospbu,
--           case-insensitive, via the has_*_access flags), p_role ('ALL' | 'Admin' | 'User'),
--           p_page, p_page_size (1..100)
-- Response: SETOF "LATAM_V2".udt_user_list_result, newest users first (was: by uuid desc)
-- Errors:   CA400 bad page size
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_list(
    p_search    text    DEFAULT NULL,
    p_app_code  text    DEFAULT 'ALL',
    p_role      text    DEFAULT 'ALL',
    p_page      integer DEFAULT 1,
    p_page_size integer DEFAULT 5
)
RETURNS SETOF "LATAM_V2".udt_user_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pattern text := "LATAM_V2".ufn_like_contains(p_search);
    v_app     text := upper(coalesce(p_app_code, 'ALL'));
BEGIN
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 100.' USING ERRCODE = 'CA400';
    END IF;

    RETURN QUERY
    WITH matches AS (
        SELECT v.*,
               row_number() OVER (ORDER BY v.app_created_at DESC NULLS LAST, v.id DESC) AS rn,
               count(*) OVER ()::integer AS total
        FROM "LATAM_V2".vw_user_summary v
        WHERE (v_pattern IS NULL OR v.name ILIKE v_pattern OR v.email ILIKE v_pattern)
          AND (coalesce(p_role, 'ALL') = 'ALL' OR v.role = p_role)
          AND (v_app = 'ALL'
               OR (v_app = 'GP' AND v.has_gpp_access)
               OR (v_app = 'SJO' AND v.has_sjo_access)
               OR (v_app = 'ROSPBU' AND v.has_rospbu_access))
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(max(total)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT m.id, m.username, m.name, m.email, m.role, m.status, m.auth_provider, m.assigned_apps,
           m.team_id, m.team_name,
           m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
