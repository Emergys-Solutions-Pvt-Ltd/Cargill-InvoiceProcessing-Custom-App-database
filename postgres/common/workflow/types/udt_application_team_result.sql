-- =====================================================================
-- latam_v3.udt_application_team_result - RESPONSE type: a team linked to an application's workflow
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_application_team_result AS (
    id          uuid,
    team_id     uuid,
    team_code   varchar(30),
    team_name   varchar(150),
    team_type   varchar(20),
    sort_order  integer,
    is_active   boolean
);
