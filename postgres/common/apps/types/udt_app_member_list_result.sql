-- =====================================================================
-- latam_v3.udt_app_member_list_result - RESPONSE type of latam_v3.usp_app_member_list: one team link of a member (H-OR-DB-002)
-- id = latam_v3.app_team_members.id (the link; remove it with latam_v3.usp_team_member_remove). A user in two teams has two rows.
-- role_codes = active TEAM / SUPER_USER workflow roles of that team in the module's application (roles come from teams;
-- ASSIGNEE roles are per invoice and ANY_USER applies to everyone, so neither is listed).
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE latam_v3.udt_app_member_list_result AS (
    id             uuid,
    user_id        uuid,
    name           varchar(200),
    email          varchar(255),
    alias          varchar(100),
    team_id        uuid,
    team           varchar(150),
    role_codes     varchar[],
    role_names     varchar[],
    created_at     timestamptz(0),
    total_items    integer,
    total_pages    integer,
    page           integer,
    page_size      integer
);
