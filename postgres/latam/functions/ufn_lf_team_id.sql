-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_team_id - owner of a Salesforce invoice -> app team: the owner is a queue (sf_group, by Id) whose name or developer name matches an app team; or the value is itself a team name / code. NULL when no match (user decision 2026-12-22: team from the SF owner queue).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_team_id(p text)
RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT coalesce(
        (SELECT t.id FROM latam.sf_group g
         JOIN latam.app_teams t ON lower(t.name) = lower(g.name) OR lower(t.code) = lower(g.developername)
         WHERE g.id = btrim(p) LIMIT 1),
        latam.ufn_lf_ref_id('team', p))
$$;
