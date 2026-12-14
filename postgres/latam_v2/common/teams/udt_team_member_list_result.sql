-- =====================================================================
-- "LATAM_V2".udt_team_member_list_result - one page row of usp_team_member_list (udt_team_member_result + paging).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_team_member_list_result CASCADE;
CREATE TYPE "LATAM_V2".udt_team_member_list_result AS (
    id          uuid,
    name        varchar(255),
    email       varchar(255),
    alias       varchar(255),
    team        varchar(255),
    total_items integer,
    total_pages integer,
    page        integer,
    page_size   integer
);
