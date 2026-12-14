-- =====================================================================
-- latam_v3.udt_workflow_state_result - RESPONSE type: a status or GP stage enabled for an application
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_state_result AS (
    id                      uuid,
    status_code             varchar(60),
    name                    varchar(150),
    kind                    varchar(10),
    is_initial              boolean,
    is_closed               boolean,
    default_owner_team_id   uuid,
    default_owner_team_name varchar(150),
    color                   varchar(20),
    sort_order              integer,
    is_active               boolean
);
