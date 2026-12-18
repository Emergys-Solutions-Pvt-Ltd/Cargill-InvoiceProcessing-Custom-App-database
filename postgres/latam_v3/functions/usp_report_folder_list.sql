-- =====================================================================
-- latam_v3.usp_report_folder_list - the report folders of the module's application that the user may open
-- Request:  p_module_id, p_user_id
-- Response: SETOF latam_v3.udt_report_folder_result ordered by sort_order, name (shares only for users with EDIT access)
-- Errors:   CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_report_folder_list(p_module_id uuid, p_user_id uuid)
RETURNS SETOF latam_v3.udt_report_folder_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app uuid;
BEGIN
    SELECT m.application_id INTO v_app FROM latam_v3.app_modules m WHERE m.id = p_module_id;
    IF v_app IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    RETURN QUERY
    SELECT f.id, a.code::text, f.name, f.description, f.sort_order, x.acc,
           (SELECT count(*)::integer FROM latam_v3.reports r
            WHERE r.folder_id = f.id AND r.module_id IN (SELECT id FROM latam_v3.app_modules WHERE application_id = v_app)),
           CASE WHEN x.acc = 'EDIT' THEN
               coalesce((SELECT jsonb_agg(jsonb_strip_nulls(jsonb_build_object(
                    'type', s.subject_type, 'teamId', s.team_id, 'userId', s.user_id, 'access', s.access)) ORDER BY s.subject_type, s.id)
                  FROM latam_v3.report_folder_shares s WHERE s.folder_id = f.id), '[]'::jsonb)
           ELSE '[]'::jsonb END
    FROM latam_v3.report_folders f
    JOIN latam_v3.app_applications a ON a.id = f.application_id
    CROSS JOIN LATERAL (SELECT latam_v3.ufn_report_folder_access(f.id, p_user_id) AS acc) x
    WHERE f.application_id = v_app AND x.acc IS NOT NULL
    ORDER BY f.sort_order, lower(f.name);
END;
$$;
