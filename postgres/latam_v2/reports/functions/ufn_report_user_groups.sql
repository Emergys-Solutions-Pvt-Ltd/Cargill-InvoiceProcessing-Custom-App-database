-- =====================================================================
-- latam_v3.ufn_report_user_groups - the report user groups (report_user_groups.code) a user is in, for one application
-- (GP: MALT, BU, HAS_TEAM; see latam_v3.report_user_group_rules for the rules, they are data)
-- Request:  p_application_id, p_user_id
-- Response: text[] of group codes (upper case), possibly empty
-- Used by: usp_report_entry_list
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_user_groups(p_application_id uuid, p_user_id uuid)
RETURNS text[]
LANGUAGE sql
STABLE
AS $$
    SELECT coalesce(array_agg(DISTINCT upper(g.code) ORDER BY upper(g.code)), '{}'::text[])
    FROM latam_v3.report_user_groups g
    WHERE g.application_id = p_application_id
      AND EXISTS (
          SELECT 1 FROM latam_v3.report_user_group_rules r
          WHERE r.group_id = g.id
            AND (   (r.rule_kind = 'USER' AND r.user_id = p_user_id)
                 OR (r.rule_kind IN ('ANY_TEAM', 'TEAM') AND EXISTS (
                        SELECT 1
                        FROM latam_v3.app_team_members tm
                        JOIN latam_v3.app_modules m ON m.id = tm.module_id
                        JOIN latam_v3.app_auth_users u ON u.id = p_user_id
                        WHERE m.application_id = p_application_id
                          AND (tm.user_id = p_user_id OR (tm.user_id IS NULL AND lower(tm.email) = lower(u.email)))
                          AND (r.rule_kind = 'ANY_TEAM' OR tm.team_id = r.team_id))))
      );
$$;
