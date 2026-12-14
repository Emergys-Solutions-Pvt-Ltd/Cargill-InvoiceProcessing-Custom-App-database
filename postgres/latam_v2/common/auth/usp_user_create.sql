-- =====================================================================
-- "LATAM_V2".usp_user_create - Settings > Users "Add user" (port of app_auth.usp_user_create)
-- Request:  p_username (kept for the API; username = email, only checked for duplicates), p_name, p_email,
--           p_role ('Admin' | 'User' -> user_type), p_auth_provider ('LOCAL' | 'AD' | 'entra'; not stored:
--           every user signs in with Entra SSO), p_password_hash (not stored: no column),
--           p_app_codes (GP / sjo / rospbu -> has_*_access), p_team_id (team_master; adds a team_user_mapping row
--           for the team's app)
-- Response: "LATAM_V2".udt_user_result
-- Errors:   CA400 bad role / provider, missing name / email, unknown application, unknown or inactive team;
--           CA409 email already used by a non-deleted user.
-- A soft-deleted user with the same email is restored (same user_id) with the new values: the unique index
-- uq_app_user_email_lower also covers deleted rows.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_create(
    p_username      text,
    p_name          text,
    p_email         text,
    p_role          text    DEFAULT 'User',
    p_auth_provider text    DEFAULT 'AD',
    p_password_hash text    DEFAULT NULL,
    p_app_codes     text[]  DEFAULT '{}',
    p_team_id       uuid    DEFAULT NULL
)
RETURNS "LATAM_V2".udt_user_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_email   text := nullif(btrim(p_email), '');
    v_name    text := nullif(btrim(p_name), '');
    v_codes   text[] := (SELECT coalesce(array_agg(upper(c)), '{}') FROM unnest(coalesce(p_app_codes, '{}')) c);
    v_actor   text := coalesce("LATAM_V2".ufn_current_user_id()::text, current_user);
    v_id      uuid;
    v_result  "LATAM_V2".udt_user_result;
BEGIN
    IF p_role IS NULL OR p_role NOT IN ('Admin', 'User') THEN
        RAISE EXCEPTION 'Role must be Admin or User.' USING ERRCODE = 'CA400';
    END IF;
    IF upper(coalesce(p_auth_provider, 'AD')) NOT IN ('LOCAL', 'AD', 'ENTRA') THEN
        RAISE EXCEPTION 'AuthProvider must be LOCAL or AD.' USING ERRCODE = 'CA400';
    END IF;
    IF v_name IS NULL THEN
        RAISE EXCEPTION 'Name is required.' USING ERRCODE = 'CA400';
    END IF;
    IF v_email IS NULL THEN
        RAISE EXCEPTION 'Email is required.' USING ERRCODE = 'CA400';
    END IF;
    PERFORM "LATAM_V2".ufn_user_app_codes_check(p_app_codes);
    IF p_team_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM "LATAM_V2".team_master WHERE team_id = p_team_id AND is_active AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Unknown or inactive team.' USING ERRCODE = 'CA400';
    END IF;
    IF EXISTS (SELECT 1 FROM "LATAM_V2".application_user
               WHERE app_deleted_at IS NULL
                 AND lower(user_email) IN (lower(v_email), lower(coalesce(nullif(btrim(p_username), ''), v_email)))) THEN
        RAISE EXCEPTION 'A user with email or username ''%'' already exists', v_email USING ERRCODE = 'CA409';
    END IF;

    -- Restore a soft-deleted user with this email, else insert
    UPDATE "LATAM_V2".application_user
       SET user_name = v_name, user_email = v_email, user_type = p_role, is_active = true,
           has_gpp_access = 'GP' = ANY (v_codes), has_sjo_access = 'SJO' = ANY (v_codes),
           has_rospbu_access = 'ROSPBU' = ANY (v_codes),
           preferred_language = NULL, preferred_view = NULL, alias = NULL,
           app_created_by = v_actor, app_created_at = now(), app_deleted_by = NULL, app_deleted_at = NULL
     WHERE lower(user_email) = lower(v_email) AND app_deleted_at IS NOT NULL
    RETURNING user_id INTO v_id;

    IF v_id IS NULL THEN
        BEGIN
            INSERT INTO "LATAM_V2".application_user (user_name, user_email, user_type, is_active,
                                             has_gpp_access, has_sjo_access, has_rospbu_access, app_created_by)
            VALUES (v_name, v_email, p_role, true,
                    'GP' = ANY (v_codes), 'SJO' = ANY (v_codes), 'ROSPBU' = ANY (v_codes), v_actor)
            RETURNING user_id INTO v_id;
        EXCEPTION WHEN unique_violation THEN
            RAISE EXCEPTION 'A user with email or username ''%'' already exists', v_email USING ERRCODE = 'CA409';
        END;
    END IF;

    IF p_team_id IS NOT NULL THEN
        PERFORM "LATAM_V2".ufn_user_team_set(v_id, p_team_id);
    END IF;

    SELECT v.id, v.username, v.name, v.email, v.role, v.status, v.auth_provider, v.assigned_apps, v.team_id, v.team_name
    INTO v_result
    FROM "LATAM_V2".vw_user_summary v WHERE v.id = v_id;
    RETURN v_result;
END;
$$;
