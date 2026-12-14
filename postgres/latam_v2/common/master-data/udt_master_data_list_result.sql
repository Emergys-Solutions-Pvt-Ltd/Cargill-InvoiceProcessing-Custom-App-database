-- =====================================================================
-- "LATAM_V2".udt_master_data_list_result - one page row of usp_master_data_list (udt_master_data_result + paging).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_master_data_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_master_data_list_result AS (
    id          uuid,
    code        varchar(255),
    name        varchar(255),
    description varchar(500),
    parent_id   uuid,
    parent_name varchar(255),
    color       varchar(20),
    sort_order  integer,
    is_active   boolean,
    updated_at  timestamp(0) with time zone,
    total_items integer,
    total_pages integer,
    page        integer,
    page_size   integer
);
