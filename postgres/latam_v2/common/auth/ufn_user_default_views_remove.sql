-- =====================================================================
-- "LATAM_V2".ufn_user_default_views_remove - forgets a deleted invoice view in every user's defaultViews
-- (application_user.preferred_view, format: see ufn_user_preferences). Called by the invoice-view delete function.
-- Request:  p_view_id (the deleted invoice view)
-- Response: integer - number of users changed
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_default_views_remove(p_view_id uuid)
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    IF p_view_id IS NULL THEN
        RETURN 0;
    END IF;
    UPDATE "LATAM_V2".application_user u
       SET preferred_view = "LATAM_V2".ufn_user_default_views_encode(
               (SELECT coalesce(jsonb_object_agg(e.key, e.value), '{}'::jsonb)
                FROM jsonb_each("LATAM_V2".ufn_user_preferences(NULL, u.preferred_view) -> 'defaultViews') e
                WHERE e.value #>> '{}' <> p_view_id::text))
     WHERE u.preferred_view ILIKE '%' || replace(p_view_id::text, '-', '') || '%';
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN v_rows;
END;
$$;
