-- =====================================================================
-- "LATAM_V2".usp_user_update - Settings > Users "Edit" / status toggle (port of app_auth.usp_user_update)
-- Request:  p_user_id; NULL = keep: p_name, p_role ('Admin'|'User'), p_status ('Active' | 'Suspended';
--           'Inactive' accepted too -> is_active), p_app_codes (replaces the has_*_access flags), p_email,
--           p_team_id (puts the user in that team for the team's app), p_clear_team (true = the user leaves
--           every team: all the user's team_user_mapping rows are soft-deleted)
-- Response: "LATAM_V2".udt_user_result
-- Errors:   CA400 bad role / status, unknown application, unknown or inactive team (keeping a team the user
--           is already in is allowed); CA404 unknown or deleted user; CA409 email taken
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_user_update(
    p_user_id    uuid,
    p_name       text    DEFAULT NULL,
    p_role       text    DEFAULT NULL,
    p_status     text    DEFAULT NULL,
    p_app_codes  text[]  DEFAULT NULL,
    p_email      text    DEFAULT NULL,
    p_team_id    uuid    DEFAULT NULL,
    p_clear_team boolean DEFAULT false
)
RETURNS "LATAM_V2".udt_user_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_codes   text[] := (SELECT array_agg(upper(c)) FROM unnest(p_app_codes) c);
    v_email   text := nullif(btrim(p_email), '');
    v_actor   text := coalesce("LATAM_V2".ufn_current_user_id()::text, current_user);
    v_rows    integer;
    v_result  "LATAM_V2".udt_user_result;
BEGIN
    IF p_role IS NOT NULL AND p_role NOT IN ('Admin', 'User') THEN
        RAISE EXCEPTION 'Role must be Admin or User.' USING ERRCODE = 'CA400';
    END IF;
    IF p_status IS NOT NULL AND p_status NOT IN ('Active', 'Suspended', 'Inactive') THEN
        RAISE EXCEPTION 'Status must be Active or Suspended.' USING ERRCODE = 'CA400';
    END IF;
    IF p_app_codes IS NOT NULL THEN
        PERFORM "LATAM_V2".ufn_user_app_codes_check(p_app_codes);
        v_codes := coalesce(v_codes, '{}');
    END IF;
    IF p_team_id IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM "LATAM_V2".team_master WHERE team_id = p_team_id AND is_active AND app_deleted_at IS NULL)
       AND NOT EXISTS (SELECT 1 FROM "LATAM_V2".team_user_mapping m JOIN "LATAM_V2".team_master t ON t.team_id = m.team_id
                       WHERE m.user_id = p_user_id AND m.team_id = p_team_id AND m.app_deleted_at IS NULL
                         AND t.app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Unknown or inactive team.' USING ERRCODE = 'CA400';
    END IF;
    IF v_email IS NOT NULL AND EXISTS (
        SELECT 1 FROM "LATAM_V2".application_user
        WHERE user_id <> p_user_id AND app_deleted_at IS NULL AND lower(user_email) = lower(v_email)) THEN
        RAISE EXCEPTION 'A user with email or username ''%'' already exists', v_email USING ERRCODE = 'CA409';
    END IF;

    BEGIN
        UPDATE "LATAM_V2".application_user
           SET user_name         = coalesce(nullif(btrim(p_name), ''), user_name),
               user_email        = coalesce(v_email, user_email),
               user_type         = coalesce(p_role, user_type),
               is_active         = CASE WHEN p_status IS NULL THEN is_active ELSE p_status = 'Active' END,
               has_gpp_access    = CASE WHEN v_codes IS NULL THEN has_gpp_access    ELSE 'GP' = ANY (v_codes) END,
               has_sjo_access    = CASE WHEN v_codes IS NULL THEN has_sjo_access    ELSE 'SJO' = ANY (v_codes) END,
               has_rospbu_access = CASE WHEN v_codes IS NULL THEN has_rospbu_access ELSE 'ROSPBU' = ANY (v_codes) END
         WHERE user_id = p_user_id AND app_deleted_at IS NULL;
        GET DIAGNOSTICS v_rows = ROW_COUNT;
    EXCEPTION WHEN unique_violation THEN
        -- the email belongs to a soft-deleted user (uq_app_user_email_lower covers deleted rows)
        RAISE EXCEPTION 'A user with email or username ''%'' already exists', v_email USING ERRCODE = 'CA409';
    END;
    IF v_rows = 0 THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;

    IF coalesce(p_clear_team, false) THEN
        UPDATE "LATAM_V2".team_user_mapping
           SET app_deleted_at = now(), app_deleted_by = v_actor
         WHERE user_id = p_user_id AND app_deleted_at IS NULL;
    ELSIF p_team_id IS NOT NULL THEN
        PERFORM "LATAM_V2".ufn_user_team_set(p_user_id, p_team_id);
    END IF;

    SELECT v.id, v.username, v.name, v.email, v.role, v.status, v.auth_provider, v.assigned_apps, v.team_id, v.team_name
    INTO v_result
    FROM "LATAM_V2".vw_user_summary v WHERE v.id = p_user_id;
    RETURN v_result;
END;
$$;
