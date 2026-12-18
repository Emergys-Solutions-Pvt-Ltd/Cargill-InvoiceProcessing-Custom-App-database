-- =====================================================================
-- latam_v3.udt_field_access_rule_input - REQUEST type (jsonb) for latam_v3.usp_field_access_rule_save (id NULL = create)
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_field_access_rule_input AS (
    id          uuid,
    screen      varchar(50),
    field_key   varchar(100),
    role_id     uuid,
    state_id    uuid,
    access      varchar(10),
    source_ref  varchar(100),
    is_active   boolean,
    condition       jsonb,          -- NULL = always; shape in tables/57_field_access_rules.sql
    source          varchar(20),    -- page_logic | layout | admin
    source_note     varchar(1000),  -- Salesforce condition text
    is_provisional  boolean         -- from Salesforce, not confirmed by Cargill
);
