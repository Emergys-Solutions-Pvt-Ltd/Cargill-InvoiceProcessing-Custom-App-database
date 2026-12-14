-- =====================================================================
-- latam_v3.udt_field_access_rule_list_result - RESPONSE type: one page of field access rules plus paging metadata
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_field_access_rule_list_result AS (
    rule        jsonb,      -- latam_v3.udt_field_access_rule_result as JSON
    total_items integer,
    total_pages integer,
    page        integer,
    page_size   integer
);
