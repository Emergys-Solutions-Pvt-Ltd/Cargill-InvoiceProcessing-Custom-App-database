-- =====================================================================
-- latam_v3.udt_app_module_result - RESPONSE type: route slug resolved to its module and application
-- Returned by: usp_app_module_get_by_slug
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_app_module_result AS (
    module_id           uuid,
    slug                varchar(100),
    name                varchar(150),
    invoice_prefix      varchar(30),
    application_id      uuid,
    application_code    varchar(50),
    db_schema           varchar(63)       -- schema of the app's invoice tables (gpp, sjo, rospbu)
);
