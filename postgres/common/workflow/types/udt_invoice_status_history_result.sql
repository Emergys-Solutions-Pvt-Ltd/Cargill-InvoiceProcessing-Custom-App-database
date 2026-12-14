-- =====================================================================
-- latam_v3.udt_invoice_status_history_result - RESPONSE type of latam_v3.usp_invoice_status_history_list
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_invoice_status_history_result AS (
    id              uuid,
    from_status     varchar(60),
    to_status       varchar(60),
    from_stage      varchar(60),
    to_stage        varchar(60),
    from_team_id    uuid,
    from_team_name  varchar(150),
    to_team_id      uuid,
    to_team_name    varchar(150),
    transition_id   uuid,
    action_kind     varchar(20),
    acting_role     varchar(40),
    actor_user_id   uuid,
    actor_name      varchar(200),
    comment         varchar(2000),
    created_at      timestamptz(0)
);
