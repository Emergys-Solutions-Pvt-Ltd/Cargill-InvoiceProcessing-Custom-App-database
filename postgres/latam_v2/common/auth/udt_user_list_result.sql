-- =====================================================================
-- "LATAM_V2".udt_user_list_result - one page row of usp_user_list (udt_user_result + paging).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_user_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_user_list_result AS (
    id            uuid,
    username      varchar(255),
    name          varchar(255),
    email         varchar(255),
    role          varchar(20),
    status        varchar(20),
    auth_provider varchar(20),
    assigned_apps text,
    team_id       uuid,
    team_name     varchar(255),
    total_items   integer,
    total_pages   integer,
    page          integer,
    page_size     integer
);
