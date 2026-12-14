-- =====================================================================
-- latam_v3.udt_workflow_transition_list_result - RESPONSE type: one page of transitions plus paging metadata
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_transition_list_result AS (
    transition  jsonb,      -- latam_v3.udt_workflow_transition_result as JSON
    total_items integer,
    total_pages integer,
    page        integer,
    page_size   integer
);
