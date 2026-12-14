-- =====================================================================
-- "LATAM_V2".udt_sjo_team_option_result - RESPONSE type of usp_sjo_invoice_send_to_previous_team: the team the
-- invoice moved to. Same columns as the old app.udt_master_data_option_result (id, code, name, parent_id, color);
-- id = team_master.team_id, code = team_code (varchar 100), name = team_name (varchar 255); parent_id / color NULL.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_team_option_result CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_team_option_result AS (
    id          uuid,
    code        varchar(100),
    name        varchar(255),
    parent_id   uuid,
    color       varchar(20)
);
