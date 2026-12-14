-- =====================================================================
-- "LATAM_V2".udt_gp_master_data_option_result - RESPONSE type: the team an invoice moved to
-- (usp_gp_invoice_send_to_previous_team). Same columns as the old app.udt_master_data_option_result.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_gp_master_data_option_result CASCADE;
CREATE TYPE "LATAM_V2".udt_gp_master_data_option_result AS (
    id          uuid,
    code        varchar(100),
    name        varchar(255),
    parent_id   uuid,
    color       varchar(20)
);
