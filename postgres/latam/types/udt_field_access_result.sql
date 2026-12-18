-- =====================================================================
-- latam.udt_field_access_result - RESPONSE type of latam.usp_field_access_get: access of one field
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam.udt_field_access_result AS (
    field_key   varchar(100),
    access      varchar(10),    -- EDITABLE / READ_ONLY / HIDDEN / REQUIRED (= editable + must be filled)
    is_default  boolean         -- true = no rule matched this user / invoice; READ_ONLY by default
);
