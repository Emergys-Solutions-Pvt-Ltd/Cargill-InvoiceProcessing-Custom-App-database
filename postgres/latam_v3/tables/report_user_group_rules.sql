CREATE TABLE IF NOT EXISTS latam_v3.report_user_group_rules (
    id         uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_user_group_rules PRIMARY KEY,
    group_id   uuid         NOT NULL CONSTRAINT fk_report_user_group_rules_group REFERENCES latam_v3.report_user_groups (id) ON DELETE CASCADE,
    rule_kind  varchar(20)  NOT NULL CONSTRAINT ck_report_user_group_rules_kind CHECK (rule_kind IN ('ANY_TEAM', 'TEAM', 'USER')),
    team_id    uuid         NULL CONSTRAINT fk_report_user_group_rules_team REFERENCES latam_v3.app_teams (id) ON DELETE CASCADE,
    user_id    uuid         NULL CONSTRAINT fk_report_user_group_rules_user REFERENCES latam_v3.app_auth_users (id) ON DELETE CASCADE,
    CONSTRAINT ck_report_user_group_rules_subject CHECK (
        (rule_kind = 'ANY_TEAM' AND team_id IS NULL AND user_id IS NULL)
        OR (rule_kind = 'TEAM' AND team_id IS NOT NULL AND user_id IS NULL)
        OR (rule_kind = 'USER' AND user_id IS NOT NULL AND team_id IS NULL))
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_user_group_rules
    ON latam_v3.report_user_group_rules (group_id, rule_kind, coalesce(team_id, user_id, '00000000-0000-0000-0000-000000000000'::uuid));

