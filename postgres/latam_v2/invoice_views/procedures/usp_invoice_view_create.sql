-- =====================================================================
-- "LATAM_V2".usp_invoice_view_create - "New View" of the invoice list
-- Request:  p_module_id, p_user_id (the creator), p_name, p_is_public, p_definition (see "LATAM_V2".invoice_views)
-- Response: "LATAM_V2".udt_invoice_view_result
-- Errors:   CA400 blank / too long name, invalid definition, CA404 unknown module,
--           CA409 the user already has a view with that name in the module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_invoice_view_create(
    p_module_id   uuid,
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
    v_def   jsonb := "LATAM_V2".ufn_invoice_view_check(p_module_id, p_user_id, p_name, p_definition);
    v_id    uuid;
BEGIN
    IF EXISTS (SELECT 1 FROM "LATAM_V2".invoice_views
               WHERE module_id = p_module_id AND created_by = p_user_id AND lower(name) = lower(v_name)) THEN
        RAISE EXCEPTION 'You already have a view named ''%''.', v_name USING ERRCODE = 'CA409';
    END IF;

    INSERT INTO "LATAM_V2".invoice_views (module_id, name, is_public, definition, created_by)
    VALUES (p_module_id, v_name, coalesce(p_is_public, false), v_def, p_user_id)
    RETURNING id INTO v_id;

    RETURN "LATAM_V2".ufn_invoice_view_row(p_module_id, v_id, p_user_id);
END;
$$;
