-- =====================================================================
-- latam_v3.udt_workflow_settings_result - RESPONSE type of latam_v3.usp_workflow_settings_get
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_workflow_settings_result AS (
    application_id              uuid,
    application_code            varchar(50),
    access_version              bigint,
    always_offer_current_status boolean
);
