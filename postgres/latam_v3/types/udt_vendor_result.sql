-- =====================================================================
-- latam_v3.udt_vendor_result - RESPONSE type: vendor dropdown entry
-- Element type of udt_lookups_result.vendors
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_vendor_result AS (
    id            uuid,
    legal_name    varchar(255),
    cuit          varchar(20)
);
