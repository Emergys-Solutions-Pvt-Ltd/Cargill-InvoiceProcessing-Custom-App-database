-- =====================================================================
-- latam_v3.usp_workflow_config_audit_list - one page of workflow configuration changes, newest first
-- Request:  p_app, p_page (1-based, clamped), p_page_size (1-200)
-- Response: SETOF latam_v3.udt_workflow_config_audit_list_result (paging columns on every row)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_workflow_config_audit_list(p_app text, p_page integer DEFAULT 1, p_page_size integer DEFAULT 50)
RETURNS SETOF latam_v3.udt_workflow_config_audit_list_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app   uuid := (latam_v3.ufn_workflow_app_resolve(p_app)).id;
    v_size  integer := least(greatest(coalesce(p_page_size, 50), 1), 200);
BEGIN
    RETURN QUERY
    WITH matches AS (
        SELECT a.*, count(*) OVER () AS total, row_number() OVER (ORDER BY a.created_at DESC, a.id) AS rn
        FROM latam_v3.app_workflow_config_audit a WHERE a.application_id = v_app
    ), paging AS (
        SELECT greatest(1, ceil(coalesce(max(total), 0)::numeric / v_size))::integer AS pages FROM matches
    ), pg AS (
        SELECT pages, least(greatest(coalesce(p_page, 1), 1), pages) AS page FROM paging
    )
    SELECT m.id, m.table_name, m.row_id, m.action, m.old_row, m.new_row, m.actor_user_id, u.name, m.created_at,
           m.total::integer, pg.pages, pg.page, v_size
    FROM matches m CROSS JOIN pg
    LEFT JOIN latam_v3.app_auth_users u ON u.id = m.actor_user_id
    WHERE m.rn BETWEEN (pg.page - 1) * v_size + 1 AND pg.page * v_size
    ORDER BY m.rn;
END;
$$;
