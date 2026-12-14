-- =====================================================================
-- "LATAM_V2".usp_invoice_view_list - the views of the invoice list "View" filter
-- Order: the built-in "All Invoices" (id NULL), the user's own views, then public views of others (by name).
-- Request:  p_module_id, p_user_id
-- Response: SETOF "LATAM_V2".udt_invoice_view_result
-- Errors:   CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_list(
    p_module_id  uuid,
    p_user_id    uuid
)
RETURNS SETOF "LATAM_V2".udt_invoice_view_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_default jsonb := "LATAM_V2".ufn_invoice_view_default(p_module_id);
BEGIN
    IF v_default IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;

    RETURN NEXT ROW(NULL::uuid, 'All Invoices'::varchar(100), true, false, v_default,
                    NULL::uuid, NULL::varchar(200), NULL::timestamptz, NULL::timestamptz)::"LATAM_V2".udt_invoice_view_result;

    RETURN QUERY
    SELECT v.id, v.name, v.is_public,
           coalesce(v.created_by = p_user_id, false),
           v.definition,
           v.created_by, u.name,
           v.created_at::timestamptz, v.updated_at::timestamptz
    FROM "LATAM_V2".invoice_views v
    LEFT JOIN app_auth.users u ON u.id = v.created_by
    WHERE v.module_id = p_module_id
      AND (v.is_public OR v.created_by = p_user_id)
    ORDER BY (v.created_by IS DISTINCT FROM p_user_id), lower(v.name);
END;
$$;
