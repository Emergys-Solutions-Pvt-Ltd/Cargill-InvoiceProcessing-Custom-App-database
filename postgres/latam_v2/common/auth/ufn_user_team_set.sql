-- =====================================================================
-- "LATAM_V2".ufn_user_team_set - puts a user in a team: the team_user_mapping row of (user, team's app)
-- is created, or re-used (moved to the team / restored after a soft delete). A user has one team per app
-- (unique user_id, app_id). The re-used row gets app_created_at = now(), so it becomes the user's team
-- shown by vw_user_summary.
-- Request:  p_user_id, p_team_id (must exist; the caller validates active / allowed)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_team_set(p_user_id uuid, p_team_id uuid)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    v_actor text := coalesce("LATAM_V2".ufn_current_user_id()::text, current_user);
BEGIN
    INSERT INTO "LATAM_V2".team_user_mapping AS m (team_id, user_id, app_id, app_created_by, app_created_at)
    SELECT t.team_id, p_user_id, t.app_id, v_actor, clock_timestamp()
    FROM "LATAM_V2".team_master t WHERE t.team_id = p_team_id
    ON CONFLICT (user_id, app_id) DO UPDATE
        SET team_id        = excluded.team_id,
            app_created_by = excluded.app_created_by,
            app_created_at = excluded.app_created_at,
            app_deleted_by = NULL,
            app_deleted_at = NULL;
END;
$$;
