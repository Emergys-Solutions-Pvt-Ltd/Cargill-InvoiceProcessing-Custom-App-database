-- =====================================================================
-- latam_v3.usp_user_create - "Add New User" (Settings / UAM)
-- Request:  user fields + p_app_codes (application codes to grant) + p_team_id (optional,
--           an active latam_v3.app_teams id - Settings > Configuration > Teams; one team per user).
--           p_password_hash is a bcrypt hash for LOCAL users, NULL for AD users.
-- Response: latam_v3.udt_user_result (the created user)
-- Errors:   CA400 invalid role / provider / unknown application code / unknown or inactive team,
--           or LOCAL without password
--           CA409 email or username already exists
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_user_create(
    p_username      text,
    p_name          text,
    p_email         text,
    p_role          text    DEFAULT 'User',
    p_auth_provider text    DEFAULT 'AD',
    p_password_hash text    DEFAULT NULL,
    p_app_codes     text[]  DEFAULT '{}',
    p_team_id       uuid    DEFAULT NULL
)
RETURNS latam_v3.udt_user_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_unknown   text;
    v_id        uuid;
    v_result    latam_v3.udt_user_result;
BEGIN
    IF p_role NOT IN ('Admin', 'User') THEN
        RAISE EXCEPTION 'Role must be Admin or User.' USING ERRCODE = 'CA400';
    END IF;
    IF p_auth_provider NOT IN ('LOCAL', 'AD') THEN
        RAISE EXCEPTION 'AuthProvider must be LOCAL or AD.' USING ERRCODE = 'CA400';
    END IF;
    IF p_auth_provider = 'LOCAL' AND p_password_hash IS NULL THEN
        RAISE EXCEPTION 'A password is required for LOCAL users.' USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg(c, ', ') INTO v_unknown
    FROM unnest(coalesce(p_app_codes, '{}')) AS c
    WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_applications a WHERE a.code = c AND a.is_active);
    IF v_unknown IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown application(s): %', v_unknown USING ERRCODE = 'CA400';
    END IF;

    IF p_team_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE id = p_team_id AND is_active) THEN
        RAISE EXCEPTION 'Unknown or inactive team.' USING ERRCODE = 'CA400';
    END IF;

    IF EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE lower(email) = lower(p_email) OR lower(username) = lower(p_username)) THEN
        RAISE EXCEPTION 'A user with email or username ''%'' already exists', p_email USING ERRCODE = 'CA409';
    END IF;

    INSERT INTO latam_v3.app_auth_users (username, name, email, role, auth_provider, password_hash, team_id)
    VALUES (p_username, p_name, p_email, p_role, p_auth_provider, p_password_hash, p_team_id)
    RETURNING id INTO v_id;

    INSERT INTO latam_v3.app_auth_user_applications (user_id, application_id)
    SELECT v_id, a.id FROM latam_v3.app_applications a WHERE a.code = ANY (p_app_codes);

    SELECT id, username, name, email, role, status, auth_provider, assigned_apps, team_id, team_name
    INTO v_result
    FROM latam_v3.vw_user_summary WHERE id = v_id;
    RETURN v_result;
END;
$$;
