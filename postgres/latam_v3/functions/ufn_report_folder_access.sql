-- =====================================================================
-- latam_v3.ufn_report_folder_access - what a user may do in a report folder: 'EDIT', 'VIEW' or NULL (no access)
-- EDIT: Admin users, the folder's creator, or a share with access EDIT. VIEW: a share with access VIEW.
-- Shares: APP_USERS (user has the application in latam_v3.app_auth_user_applications), TEAM (member of the team in the
-- application), USER. See latam_v3.report_folders.
-- Used by: ufn_report_row, usp_report_list, usp_report_folder_list, report create / update / delete
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_folder_access(p_folder_id uuid, p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE
AS $$
    SELECT CASE
        WHEN f.id IS NULL THEN NULL
        WHEN EXISTS (SELECT 1 FROM latam_v3.app_auth_users u WHERE u.id = p_user_id AND u.role = 'Admin') OR f.created_by = p_user_id THEN 'EDIT'
        ELSE (
            SELECT CASE max(CASE s.access WHEN 'EDIT' THEN 2 ELSE 1 END) WHEN 2 THEN 'EDIT' WHEN 1 THEN 'VIEW' END
            FROM latam_v3.report_folder_shares s
            WHERE s.folder_id = f.id
              AND (   (s.subject_type = 'USER' AND s.user_id = p_user_id)
                   OR (s.subject_type = 'APP_USERS' AND EXISTS (
                           SELECT 1 FROM latam_v3.app_auth_user_applications ua
                           WHERE ua.user_id = p_user_id AND ua.application_id = f.application_id))
                   OR (s.subject_type = 'TEAM' AND EXISTS (
                           SELECT 1 FROM latam_v3.app_team_members tm
                           JOIN latam_v3.app_modules m ON m.id = tm.module_id
                           JOIN latam_v3.app_auth_users u ON u.id = p_user_id
                           WHERE m.application_id = f.application_id AND tm.team_id = s.team_id
                             AND (tm.user_id = p_user_id OR (tm.user_id IS NULL AND lower(tm.email) = lower(u.email))))))
        )
    END
    FROM latam_v3.report_folders f
    WHERE f.id = p_folder_id;
$$;
