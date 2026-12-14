-- =====================================================================
-- "LATAM_V2".usp_user_touch_last_login - records a sign-in (port of app_auth.usp_user_touch_last_login).
-- application_user has no last_login_at column: nothing is stored, the function only answers 0 rows.
-- Request:  p_user_id
-- Response: "LATAM_V2".udt_row_count_result (rows_affected = 0)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_touch_last_login(p_user_id uuid)
RETURNS "LATAM_V2".udt_row_count_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(0)::"LATAM_V2".udt_row_count_result;
$$;
