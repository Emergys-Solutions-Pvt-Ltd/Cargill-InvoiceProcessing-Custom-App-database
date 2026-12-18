-- =====================================================================
-- latam.usp_integration_set_next_run - scheduler: store the next automatic run time
-- Request:  p_integration_id, p_next_run_at (NULL = not scheduled)
-- Response: latam.udt_row_count_result
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_integration_set_next_run(p_integration_id uuid, p_next_run_at timestamptz)
RETURNS latam.udt_row_count_result
LANGUAGE sql
AS $$
    WITH upd AS (
        UPDATE latam.app_integrations SET next_run_at = p_next_run_at WHERE id = p_integration_id RETURNING 1
    )
    SELECT ROW(count(*)::integer)::latam.udt_row_count_result FROM upd;
$$;
