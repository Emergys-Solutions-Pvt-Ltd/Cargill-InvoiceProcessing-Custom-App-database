-- =====================================================================
-- latam_v3.usp_user_touch_last_login - stamps last_login_at after a successful login
-- Request:  p_user_id
-- Response: latam_v3.udt_row_count_result
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_user_touch_last_login(p_user_id uuid)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    UPDATE latam_v3.app_auth_users SET last_login_at = now() WHERE id = p_user_id;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
