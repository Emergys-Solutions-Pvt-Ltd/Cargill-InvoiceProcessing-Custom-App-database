-- =====================================================================
-- latam_v3.udt_workflow_transition_result - RESPONSE type: a transition rule with display names
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_transition_result AS (
    id                          uuid,
    actor_role_id               uuid,
    actor_role_code             varchar(40),
    from_state_id               uuid,
    from_status                 varchar(60),
    process_id                  uuid,
    process_name                varchar(150),
    path                        varchar(10),
    country_id                  uuid,
    owner_team_id               uuid,
    owner_team_name             varchar(150),
    action_kind                 varchar(20),
    to_state_id                 uuid,
    to_status                   varchar(60),
    to_stage_id                 uuid,
    to_stage                    varchar(60),
    guard_codes                 text[],
    next_owner_team_id          uuid,
    next_owner_team_name        varchar(150),
    requires_assignee_role_id   uuid,
    clears_assignee_role_ids    uuid[],
    set_flags                   jsonb,
    sort_order                  integer,
    source_ref                  varchar(100),
    notes                       varchar(500),
    is_active                   boolean,
    reopens_closed              boolean     -- may start from a closed status (H-OR-DB-003)
);
