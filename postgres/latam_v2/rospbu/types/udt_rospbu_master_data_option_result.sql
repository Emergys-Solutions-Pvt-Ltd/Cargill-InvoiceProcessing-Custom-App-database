-- =====================================================================
-- "LATAM_V2".udt_rospbu_master_data_option_result - RESPONSE type of usp_rospbu_invoice_send_to_previous_team:
-- the team the invoice moved to (same columns as old app.udt_master_data_option_result).
-- id = team_master.team_id, code = team_code, name = team_name; parent_id / color are always NULL.
-- Changed: code varchar(100) / name varchar(255) (team_master widths; old 30 / 150).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_rospbu_master_data_option_result CASCADE;
CREATE TYPE "LATAM_V2".udt_rospbu_master_data_option_result AS (
    id         uuid,
    code       varchar(100),
    name       varchar(255),
    parent_id  uuid,
    color      varchar(20)
);
