-- =====================================================================
-- "LATAM_V2".udt_team_member_result - one team member of an app (port of app.udt_team_member_result);
-- id = team_user_mapping.team_user_id. name / email / alias / team widened to varchar(255).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_team_member_result CASCADE;
CREATE TYPE "LATAM_V2".udt_team_member_result AS (
    id    uuid,
    name  varchar(255),
    email varchar(255),
    alias varchar(255),
    team  varchar(255)
);
