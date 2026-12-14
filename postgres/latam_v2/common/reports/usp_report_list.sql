-- =====================================================================
-- "LATAM_V2".usp_report_list - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_list(p_module_id uuid, p_user_id uuid, p_ownership text DEFAULT 'ALL'::text, p_type text DEFAULT 'ALL'::text, p_search text DEFAULT NULL::text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 10)
 RETURNS SETOF "LATAM_V2".udt_report_list_result
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    v_pattern   text := "LATAM_V2".ufn_like_contains(p_search);
    v_ownership text := upper(coalesce(nullif(btrim(p_ownership), ''), 'ALL'));
    v_type      text := upper(coalesce(nullif(btrim(p_type), ''), 'ALL'));
    v_since     timestamptz := now() - interval '30 days';
BEGIN
    IF v_ownership NOT IN ('ALL', 'MINE', 'PUBLIC') THEN
        RAISE EXCEPTION 'Ownership must be ALL, MINE or PUBLIC.' USING ERRCODE = 'CA400';
    END IF;
    IF v_type NOT IN ('ALL', 'RECENTLY_VIEWED', 'RECENTLY_CREATED', 'SUBSCRIBED') THEN
        RAISE EXCEPTION 'Type must be ALL, RECENTLY_VIEWED, RECENTLY_CREATED or SUBSCRIBED.' USING ERRCODE = 'CA400';
    END IF;
    IF p_page_size IS NULL OR p_page_size NOT BETWEEN 1 AND 100 THEN
        RAISE EXCEPTION 'PageSize must be between 1 and 100.' USING ERRCODE = 'CA400';
    END IF;

    RETURN QUERY
    WITH visible AS (
        SELECT r.id, r.name, r.description, r.is_public, (r.created_by = p_user_id) AS is_owner, r.report_type,
               r.created_by, left(u.user_name, 200)::varchar(200) AS created_by_name, r.created_at,  -- user_name is varchar(255)
               (rs.report_id IS NOT NULL) AS is_subscribed, rv.viewed_at
        FROM "LATAM_V2".reports r
        LEFT JOIN "LATAM_V2".application_user u ON u.user_id = r.created_by
        LEFT JOIN "LATAM_V2".report_subscriptions rs ON rs.report_id = r.id AND rs.user_id = p_user_id
        LEFT JOIN "LATAM_V2".report_views rv ON rv.report_id = r.id AND rv.user_id = p_user_id
        WHERE r.module_id = p_module_id
          AND (r.is_public OR r.created_by = p_user_id)
          AND (v_ownership = 'ALL'
               OR (v_ownership = 'MINE' AND r.created_by = p_user_id)
               OR (v_ownership = 'PUBLIC' AND r.is_public))
          AND (v_type = 'ALL'
               OR (v_type = 'RECENTLY_VIEWED' AND rv.viewed_at >= v_since)
               OR (v_type = 'RECENTLY_CREATED' AND r.created_at >= v_since)
               OR (v_type = 'SUBSCRIBED' AND rs.report_id IS NOT NULL))
          AND (v_pattern IS NULL OR r.name ILIKE v_pattern OR r.description ILIKE v_pattern)
    ),
    matches AS (
        SELECT v.*,
               row_number() OVER (ORDER BY
                   CASE WHEN v_type = 'RECENTLY_VIEWED' THEN v.viewed_at END DESC NULLS LAST,
                   v.created_at DESC, v.id) AS rn,
               count(*) OVER ()::integer AS total
        FROM visible v
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(max(total)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT m.id, m.name, m.description, m.is_public, coalesce(m.is_owner, false), m.report_type,
           m.created_by, m.created_by_name, m.created_at::timestamptz, m.is_subscribed, m.viewed_at::timestamptz,
           m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$function$
;
