-- =====================================================================
-- "LATAM_V2".usp_invoice_view_delete - "Delete View" of the invoice list (creator only)
-- Users who had it as their last chosen view (app_auth.users.preferences -> defaultViews) lose that entry and
-- fall back to "All Invoices".
-- Request:  p_module_id, p_view_id, p_user_id
-- Response: app.udt_row_count_result (1)
-- Errors:   CA404 not found (or a private view of another user), CA409 not the creator
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_delete(
    p_module_id  uuid,
    p_view_id    uuid,
    p_user_id    uuid
)
RETURNS app.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_view  "LATAM_V2".udt_invoice_view_result := "LATAM_V2".ufn_invoice_view_row(p_module_id, p_view_id, p_user_id);
    v_rows  integer;
BEGIN
    IF v_view.id IS NULL THEN
        RAISE EXCEPTION 'View not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_view.is_owner THEN
        RAISE EXCEPTION 'Only the creator of a view can delete it.' USING ERRCODE = 'CA409';
    END IF;

    DELETE FROM "LATAM_V2".invoice_views WHERE id = p_view_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;

    UPDATE app_auth.users u
    SET preferences = jsonb_set(u.preferences, '{defaultViews}',
            coalesce((SELECT jsonb_object_agg(e.key, e.value) FROM jsonb_each(u.preferences->'defaultViews') e
                      WHERE e.value <> to_jsonb(p_view_id::text)), '{}'::jsonb))
    WHERE jsonb_typeof(u.preferences->'defaultViews') = 'object'
      AND EXISTS (SELECT 1 FROM jsonb_each_text(u.preferences->'defaultViews') e WHERE e.value = p_view_id::text);

    RETURN ROW(v_rows)::app.udt_row_count_result;
END;
$$;
