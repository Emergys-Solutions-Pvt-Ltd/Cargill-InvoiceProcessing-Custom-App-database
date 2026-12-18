-- =====================================================================
-- latam_v3.udt_workflow_config_audit_list_result - RESPONSE type: one page of workflow config changes
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_config_audit_list_result AS (
    id              uuid,
    table_name      varchar(63),
    row_id          uuid,
    action          char(1),
    old_row         jsonb,
    new_row         jsonb,
    actor_user_id   uuid,
    actor_name      varchar(200),
    created_at      timestamptz(0),
    total_items     integer,
    total_pages     integer,
    page            integer,
    page_size       integer
);
