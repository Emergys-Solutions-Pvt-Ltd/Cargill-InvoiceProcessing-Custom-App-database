-- =====================================================================
-- "LATAM_V2".ufn_invoice_view_row - one saved view as p_user_id sees it ("LATAM_V2".udt_invoice_view_result), or NULL when
-- the view does not exist in p_module_id or the user may not see it (private view of someone else).
-- Used by: usp_invoice_view_create / _update / _delete / _run
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_view_row(p_module_id uuid, p_view_id uuid, p_user_id uuid)
RETURNS "LATAM_V2".udt_invoice_view_result
LANGUAGE sql
STABLE
AS $$
    SELECT v.id, v.name, v.is_public,
           coalesce(v.created_by = p_user_id, false),
           v.definition,
           v.created_by, u.name,
           v.created_at, v.updated_at
    FROM "LATAM_V2".invoice_views v
    LEFT JOIN app_auth.users u ON u.id = v.created_by
    WHERE v.id = p_view_id
      AND v.module_id = p_module_id
      AND (v.is_public OR v.created_by = p_user_id);
$$;
