-- =====================================================================
-- "LATAM_V2".usp_master_data_list - one page of a Configuration list (port of app.usp_master_data_list)
-- Request:  p_entity, p_search (name / code contains), p_parent_id (teams / statuses: application app_id),
--           p_include_inactive, p_page, p_page_size (1..100)
-- Response: SETOF "LATAM_V2".udt_master_data_list_result ordered by sort_order, name
-- Errors:   CA400 bad page size; CA404 unknown list
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_master_data_list(
    p_entity           text,
    p_search           text    DEFAULT NULL,
    p_parent_id        uuid    DEFAULT NULL,
    p_include_inactive boolean DEFAULT true,
    p_page             integer DEFAULT 1,
    p_page_size        integer DEFAULT 10
)
RETURNS SETOF "LATAM_V2".udt_master_data_list_result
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
        SELECT b.*,
               row_number() OVER (ORDER BY b.sort_order, lower(b.parent_name), lower(b.name), b.id) AS rn,
               count(*) OVER ()::integer AS total
        FROM "LATAM_V2".ufn_master_data_rows(p_entity) b
        WHERE (v_pattern IS NULL OR b.name ILIKE v_pattern OR b.code ILIKE v_pattern OR b.description ILIKE v_pattern)
          AND (p_parent_id IS NULL OR b.parent_id = p_parent_id)
          AND (coalesce(p_include_inactive, true) OR b.is_active)
    ),
    paging AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page
        FROM (SELECT greatest(1, ceil(max(total)::numeric / p_page_size))::integer AS pages FROM matches) t
    )
    SELECT m.id, m.code, m.name, m.description, m.parent_id, m.parent_name, m.color,
           m.sort_order, m.is_active, m.updated_at, m.total, p.pages, p.page, p_page_size
    FROM matches m CROSS JOIN paging p
    WHERE m.rn BETWEEN (p.page - 1) * p_page_size + 1 AND p.page * p_page_size
    ORDER BY m.rn;
END;
$$;
