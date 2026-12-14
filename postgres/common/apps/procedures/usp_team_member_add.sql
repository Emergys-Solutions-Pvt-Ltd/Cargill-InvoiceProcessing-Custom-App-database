-- =====================================================================
-- latam_v3.usp_team_member_add - Admin Configuration "Add Member"
-- Request:  p_module_id, p_name, p_email, p_alias (NULL/blank = name lower-cased without
--           spaces), p_team (team name). Links user_id when the email matches a user.
-- Response: latam_v3.udt_team_member_result (the added member)
-- Errors:   CA400 unknown team, CA404 unknown module, CA409 email already in this team on this module
-- A user may be in several teams of a module (H-OR-DB-002): one row per team; remove = remove that team link.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_team_member_add(
    p_module_id uuid,
    p_name      text,
    p_email     text,
    p_alias     text DEFAULT NULL,
    p_team      text DEFAULT 'Reception Team'
)
RETURNS latam_v3.udt_team_member_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_team_id   uuid;
    v_result    latam_v3.udt_team_member_result;
BEGIN
    SELECT id INTO v_team_id FROM latam_v3.app_teams WHERE name = p_team AND is_active;
    IF v_team_id IS NULL THEN
        RAISE EXCEPTION 'Unknown team ''%''', coalesce(p_team, '') USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_modules WHERE id = p_module_id) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF EXISTS (SELECT 1 FROM latam_v3.app_team_members WHERE module_id = p_module_id AND team_id = v_team_id AND lower(email) = lower(p_email)) THEN
        RAISE EXCEPTION '''%'' is already in team ''%'' of this application', p_email, p_team USING ERRCODE = 'CA409';
    END IF;

    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
    VALUES (p_module_id, v_team_id,
            (SELECT id FROM latam_v3.app_auth_users WHERE lower(email) = lower(p_email)),
            p_name, p_email,
            coalesce(nullif(btrim(p_alias), ''), lower(replace(p_name, ' ', ''))))
    RETURNING id, name, email, alias, p_team
    INTO v_result;

    RETURN v_result;
END;
$$;
