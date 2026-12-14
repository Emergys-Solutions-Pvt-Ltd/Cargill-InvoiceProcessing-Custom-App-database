-- =====================================================================
-- "LATAM_V2".usp_team_list - team names for the Admin Configuration team dropdown (port of app.usp_team_list)
-- Teams are per application now (team_master.app_id). The old function had no parameter; a new optional
-- p_module_id selects the app (the backend should pass the module it is configuring).
-- Request:  p_module_id (application_master.app_id; NULL = every app, distinct names)
-- Response: SETOF "LATAM_V2".udt_lookup_value_result, active teams ordered by team_code (no sort_order column yet)
-- =====================================================================
DROP FUNCTION IF EXISTS "LATAM_V2".usp_team_list();
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_team_list(p_module_id uuid DEFAULT NULL)
RETURNS SETOF "LATAM_V2".udt_lookup_value_result
LANGUAGE sql
STABLE
AS $$
    SELECT t.team_name::varchar(255), (row_number() OVER (ORDER BY min(t.team_code), t.team_name))::integer
    FROM "LATAM_V2".team_master t
    WHERE t.is_active AND t.app_deleted_at IS NULL
      AND (p_module_id IS NULL OR t.app_id = p_module_id)
    GROUP BY t.team_name
    ORDER BY min(t.team_code), t.team_name;
$$;
