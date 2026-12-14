-- =====================================================================
-- "LATAM_V2".usp_invoice_view_update - "Edit View" of the invoice list (creator only)
-- Request:  p_module_id, p_view_id, p_user_id, p_name, p_is_public, p_definition (see "LATAM_V2".invoice_views)
-- Response: "LATAM_V2".udt_invoice_view_result
-- Errors:   CA400 blank / too long name, invalid definition, CA404 not found (or a private view of another user),
--           CA409 not the creator, name already used by another view of the user
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_update(
    p_module_id   uuid,
    p_view_id     uuid,
    p_user_id     uuid,
    p_name        text,
    p_is_public   boolean DEFAULT false,
    p_definition  jsonb   DEFAULT NULL
)
RETURNS "LATAM_V2".udt_invoice_view_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_name  text := btrim(coalesce(p_name, ''));
    v_view  "LATAM_V2".udt_invoice_view_result := "LATAM_V2".ufn_invoice_view_row(p_module_id, p_view_id, p_user_id);
    v_def   jsonb;
BEGIN
    IF v_view.id IS NULL THEN
        RAISE EXCEPTION 'View not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT v_view.is_owner THEN
        RAISE EXCEPTION 'Only the creator of a view can change it.' USING ERRCODE = 'CA409';
    END IF;
    v_def := "LATAM_V2".ufn_invoice_view_check(p_module_id, p_user_id, p_name, p_definition);
    IF EXISTS (SELECT 1 FROM "LATAM_V2".invoice_views
               WHERE module_id = p_module_id AND created_by = p_user_id AND lower(name) = lower(v_name) AND id <> p_view_id) THEN
        RAISE EXCEPTION 'You already have a view named ''%''.', v_name USING ERRCODE = 'CA409';
    END IF;

    UPDATE "LATAM_V2".invoice_views
    SET name = v_name,
        is_public = coalesce(p_is_public, false),
        definition = v_def,
        updated_at = now()
    WHERE id = p_view_id;

    RETURN "LATAM_V2".ufn_invoice_view_row(p_module_id, p_view_id, p_user_id);
END;
$$;
