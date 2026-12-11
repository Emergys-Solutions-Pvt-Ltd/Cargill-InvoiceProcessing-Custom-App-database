-- =====================================================================
-- app.udt_field_access_result - RESPONSE type of app.usp_field_access_get: access of one field
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app.udt_field_access_result AS (
    field_key   varchar(100),
    access      varchar(10)
);
