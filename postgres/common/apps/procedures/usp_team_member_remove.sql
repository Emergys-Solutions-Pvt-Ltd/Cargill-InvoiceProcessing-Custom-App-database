-- =====================================================================
-- latam_v3.usp_team_member_remove - Admin Configuration "Remove Member" (multi-select)
-- Request:  p_module_id, p_member_ids; ids belonging to another module are ignored
-- Response: latam_v3.udt_row_count_result (members removed)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_team_member_remove(p_module_id uuid, p_member_ids uuid[])
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_rows integer;
BEGIN
    DELETE FROM latam_v3.app_team_members
    WHERE module_id = p_module_id AND id = ANY (coalesce(p_member_ids, '{}'));
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
