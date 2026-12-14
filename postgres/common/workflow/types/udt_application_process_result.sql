-- =====================================================================
-- latam_v3.udt_application_process_result - RESPONSE type of latam_v3.usp_application_process_list / usp_application_process_save
-- Same first five columns as latam_v3.udt_master_data_option_result (id = latam_v3.app_processes.id, code, name, parent_id / color always NULL),
-- plus is_active = the process and its link to the application are both active (H-BE-DB-001).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_application_process_result AS (
    id          uuid,
    code        varchar(30),
    name        varchar(150),
    parent_id   uuid,
    color       varchar(20),
    is_active   boolean
);
