-- =====================================================================
-- latam_v3.udt_workflow_option_result - RESPONSE type of latam_v3.usp_workflow_options_get: one status option
-- is_current = the invoice's current status (always offered; transition_id NULL, saving changes nothing).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_option_result AS (
    transition_id               uuid,
    action_kind                 varchar(20),
    acting_role_code            varchar(40),
    to_status                   varchar(60),
    to_status_name              varchar(150),
    to_stage                    varchar(60),
    next_team_id                uuid,
    next_team_name              varchar(150),
    guard_codes                 text[],
    requires_assignee_role_code varchar(40),
    is_current                  boolean,
    sort_order                  integer
);
