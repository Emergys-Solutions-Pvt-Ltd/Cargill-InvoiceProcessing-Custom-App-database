-- =====================================================================
-- latam.udt_workflow_state_input - REQUEST type (jsonb) for latam.usp_workflow_state_save (id NULL = create)
-- status_code must exist in latam.app_statuses (Configuration > Statuses); matched case-insensitively.
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam.udt_workflow_state_input AS (
    id                      uuid,
    status_code             varchar(60),
    kind                    varchar(10),
    is_initial              boolean,
    is_closed               boolean,
    default_owner_team_id   uuid,
    color                   varchar(20),
    sort_order              integer,
    is_active               boolean
);
