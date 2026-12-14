-- =====================================================================
-- "LATAM_V2".udt_master_data_result - one Configuration list item (port of app.udt_master_data_result);
-- code / name / parent_name widened to varchar(255) (LATAM_V2 master sizes).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_master_data_result CASCADE;
CREATE TYPE "LATAM_V2".udt_master_data_result AS (
    id          uuid,
    code        varchar(255),
    name        varchar(255),
    description varchar(500),
    parent_id   uuid,
    parent_name varchar(255),
    color       varchar(20),
    sort_order  integer,
    is_active   boolean,
    updated_at  timestamp(0) with time zone
);
