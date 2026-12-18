-- =====================================================================
-- latam_v3.udt_application_team_input - REQUEST type (jsonb) for latam_v3.usp_application_team_save
-- id NULL = link a team to the application (team_id required); else update that link.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_application_team_input AS (
    id          uuid,
    team_id     uuid,
    team_type   varchar(20),
    sort_order  integer,
    is_active   boolean
);
