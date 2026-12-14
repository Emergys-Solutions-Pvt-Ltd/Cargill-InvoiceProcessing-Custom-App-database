-- =====================================================================
-- "LATAM_V2".usp_team_member_add - Admin Configuration "Add Member" (port of app.usp_team_member_add)
-- A member is now an existing application_user (found by email) put in a team of the app: a team_user_mapping row
-- (one team per user and app; a soft-deleted row of the same user and app is restored).
-- The alias is stored on application_user.alias: p_alias when given, else the user's current alias, else the name
-- lower-cased without spaces (as before). p_name is only used for that default (the user's name is not changed).
-- Request:  p_module_id, p_name, p_email, p_alias, p_team (team name of this app, default 'Reception Team')
-- Response: "LATAM_V2".udt_team_member_result
-- Errors:   CA400 unknown team; CA404 unknown module / 'No user with this email.'; CA409 already a member
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_team_member_add(
    p_module_id uuid,
    p_name      text,
    p_email     text,
    p_alias     text DEFAULT NULL,
    p_team      text DEFAULT 'Reception Team'
)
RETURNS "LATAM_V2".udt_team_member_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_team_id uuid;
    v_user    "LATAM_V2".application_user;
    v_id      uuid;
    v_actor   text := coalesce("LATAM_V2".ufn_current_user_id()::text, current_user);
    v_result  "LATAM_V2".udt_team_member_result;
BEGIN
    IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master WHERE app_id = p_module_id AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    SELECT team_id INTO v_team_id FROM "LATAM_V2".team_master
    WHERE app_id = p_module_id AND team_name = p_team AND is_active AND app_deleted_at IS NULL;
    IF v_team_id IS NULL THEN
        RAISE EXCEPTION 'Unknown team ''%''', coalesce(p_team, '') USING ERRCODE = 'CA400';
    END IF;
    SELECT * INTO v_user FROM "LATAM_V2".application_user
    WHERE lower(user_email) = lower(btrim(p_email)) AND app_deleted_at IS NULL;
    IF v_user.user_id IS NULL THEN
        RAISE EXCEPTION 'No user with this email.' USING ERRCODE = 'CA404';
    END IF;
    IF EXISTS (SELECT 1 FROM "LATAM_V2".team_user_mapping
               WHERE app_id = p_module_id AND user_id = v_user.user_id AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION '''%'' is already a member of this application', p_email USING ERRCODE = 'CA409';
    END IF;

    UPDATE "LATAM_V2".application_user
       SET alias = coalesce(nullif(btrim(p_alias), ''), alias,
                            lower(replace(coalesce(nullif(btrim(p_name), ''), user_name), ' ', '')))
     WHERE user_id = v_user.user_id;

    INSERT INTO "LATAM_V2".team_user_mapping AS m (team_id, user_id, app_id, app_created_by, app_created_at)
    VALUES (v_team_id, v_user.user_id, p_module_id, v_actor, clock_timestamp())
    ON CONFLICT (user_id, app_id) DO UPDATE           -- only a soft-deleted row can be left here
        SET team_id = excluded.team_id, app_created_by = excluded.app_created_by,
            app_created_at = excluded.app_created_at, app_deleted_by = NULL, app_deleted_at = NULL
    RETURNING m.team_user_id INTO v_id;

    SELECT m.team_user_id, u.user_name, u.user_email, u.alias, t.team_name
    INTO v_result
    FROM "LATAM_V2".team_user_mapping m
    JOIN "LATAM_V2".application_user u    ON u.user_id = m.user_id
    JOIN "LATAM_V2".team_master t ON t.team_id = m.team_id
    WHERE m.team_user_id = v_id;
    RETURN v_result;
END;
$$;
