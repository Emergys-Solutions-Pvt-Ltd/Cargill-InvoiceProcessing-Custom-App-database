-- =====================================================================
-- "LATAM_V2".ufn_current_user_id - the app user making the change (session setting app.user_id,
-- set by the backend's callFunctionAs); NULL when not set or not a uuid.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_current_user_id()
RETURNS uuid
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v text := nullif(current_setting('app.user_id', true), '');
BEGIN
    IF v ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$' THEN
        RETURN v::uuid;
    END IF;
    RETURN NULL;
END;
$$;
