-- =====================================================================
-- latam_v3.udt_workflow_transition_input - REQUEST type (jsonb) for latam_v3.usp_workflow_transition_save (id NULL = create)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_transition_input AS (
    id                          uuid,
    actor_role_id               uuid,
    from_state_id               uuid,
    process_id                  uuid,
    path                        varchar(10),
    country_id                  uuid,
    owner_team_id               uuid,
    action_kind                 varchar(20),
    to_state_id                 uuid,
    to_stage_id                 uuid,
    guard_codes                 text[],
    next_owner_team_id          uuid,
    requires_assignee_role_id   uuid,
    clears_assignee_role_ids    uuid[],
    set_flags                   jsonb,
    sort_order                  integer,
    source_ref                  varchar(100),
    notes                       varchar(500),
    is_active                   boolean,
    reopens_closed              boolean     -- may start from a closed status (H-OR-DB-003)
);
