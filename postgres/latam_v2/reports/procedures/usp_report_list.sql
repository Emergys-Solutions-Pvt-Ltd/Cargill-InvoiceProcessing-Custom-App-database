-- =====================================================================
-- latam_v3.usp_report_list - Reports tab list of one application module, for one user
-- Visible: public reports, the user's own (private) reports, and reports in folders the user may view (ufn_report_folder_access).
-- Request:  p_module_id, p_user_id,
--           p_ownership  'ALL' | 'MINE' (created by the user) | 'PUBLIC' (is_public)
--           p_type       'ALL' | 'RECENTLY_VIEWED' (opened by the user in the last 30 days, last viewed first)
--                        | 'RECENTLY_CREATED' (created in the last 30 days) | 'SUBSCRIBED' (the user subscribed)
--           p_search (name or description contains, case-insensitive),
--           p_page (1-based, clamped), p_page_size (1-100),
--           p_folder_id (only the reports of this folder; NULL = all)
-- Response: SETOF latam_v3.udt_report_list_result (paging columns on every row); newest first,
--           except RECENTLY_VIEWED (last viewed first)
-- Errors:   CA400 invalid ownership / type / page size
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_report_list(
    p_module_id   uuid,
    p_user_id     uuid,
    p_ownership   text    DEFAULT 'ALL',
    p_type        text    DEFAULT 'ALL',
    p_search      text    DEFAULT NULL,
    p_page        integer DEFAULT 1,
    p_page_size   integer DEFAULT 10,
    p_folder_id   uuid    DEFAULT NULL
)
RETURNS SETOF latam_v3.udt_report_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_pattern   text := latam_v3.ufn_like_contains(p_search);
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
               r.created_by, u.name AS created_by_name, r.created_at,
               (rs.report_id IS NOT NULL) AS is_subscribed, rv.viewed_at,
               r.folder_id, f.name AS folder_name,
               coalesce(r.created_by = p_user_id, false)
                 OR EXISTS (SELECT 1 FROM latam_v3.app_auth_users au WHERE au.id = p_user_id AND au.role = 'Admin')
                 OR coalesce(latam_v3.ufn_report_folder_access(r.folder_id, p_user_id) = 'EDIT', false) AS can_edit
        FROM latam_v3.reports r
        LEFT JOIN latam_v3.app_auth_users u ON u.id = r.created_by
        LEFT JOIN latam_v3.report_folders f ON f.id = r.folder_id
        LEFT JOIN latam_v3.report_subscriptions rs ON rs.report_id = r.id AND rs.user_id = p_user_id
        LEFT JOIN latam_v3.report_views rv ON rv.report_id = r.id AND rv.user_id = p_user_id
        WHERE r.module_id = p_module_id
          AND (r.is_public OR r.created_by = p_user_id OR latam_v3.ufn_report_folder_access(r.folder_id, p_user_id) IS NOT NULL)
          AND (p_folder_id IS NULL OR r.folder_id = p_folder_id)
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
           m.total, p.pages, p.page, p_page_size,
           m.folder_id, m.folder_name::varchar(200), coalesce(m.can_edit, false)
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
