-- =====================================================================
-- latam_v3.udt_workflow_role_input - REQUEST type (jsonb) for latam_v3.usp_workflow_role_save (id NULL = create)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_role_input AS (
    id                          uuid,
    code                        varchar(40),
    name                        varchar(150),
    role_kind                   varchar(20),
    team_id                     uuid,
    assignee_source             varchar(20),
    precedence                  integer,
    inherits_owner_team_rules   boolean,
    is_active                   boolean
);
