-- =====================================================================
-- app.udt_field_access_rule_result - RESPONSE type: a field access rule with display names
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_field_access_rule_result AS (
    id          uuid,
    screen      varchar(50),
    field_key   varchar(100),
    role_id     uuid,
    role_code   varchar(40),
    state_id    uuid,
    status_code varchar(60),
    access      varchar(10),
    source_ref  varchar(100),
    is_active   boolean
);
