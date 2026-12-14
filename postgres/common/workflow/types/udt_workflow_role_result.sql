-- =====================================================================
-- latam_v3.udt_workflow_role_result - RESPONSE type: a workflow role of an application
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_role_result AS (
    id                          uuid,
    code                        varchar(40),
    name                        varchar(150),
    role_kind                   varchar(20),
    team_id                     uuid,
    team_name                   varchar(150),
    assignee_source             varchar(20),
    precedence                  integer,
    inherits_owner_team_rules   boolean,
    is_active                   boolean
);
