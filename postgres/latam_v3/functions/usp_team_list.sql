-- =====================================================================
-- latam_v3.usp_team_list - active team (queue) names for the Team Assignment filter / Add Member
-- Teams are maintained under Settings > Configuration > Teams.
-- Request:  none
-- Response: SETOF latam_v3.udt_lookup_value_result
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_team_list()
RETURNS SETOF latam_v3.udt_lookup_value_result
LANGUAGE sql
STABLE
AS $$
    SELECT name::varchar(160), (row_number() OVER (ORDER BY sort_order, id))::integer
    FROM latam_v3.app_teams
    WHERE is_active
    ORDER BY sort_order, id;
$$;
