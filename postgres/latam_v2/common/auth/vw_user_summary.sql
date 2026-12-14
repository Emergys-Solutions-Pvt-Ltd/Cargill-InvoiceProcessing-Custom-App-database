-- =====================================================================
-- "LATAM_V2".vw_user_summary - every non-deleted app user in the old app_auth.vw_user_summary shape.
--   username      = user_email (LATAM_V2 has no username column)
--   role          = user_type ('Admin' | 'User'; NULL counts as 'User')
--   status        = 'Active' when is_active, otherwise 'Suspended' (the backend's UserStatus values)
--   auth_provider = 'AD' (Microsoft Entra ID SSO, the backend's value; LATAM_V2 has no provider column)
--   assigned_apps = old comma-separated application codes from the has_*_access flags: 'GP,sjo,rospbu'
--   password_hash = NULL (no password column: password sign-in is not implemented yet)
--   team_id/name  = the user's most recently assigned active team_user_mapping row (one row per user and
--                   app); ties broken by application order GP, SJO, ROSPBU.
-- =====================================================================
CREATE OR REPLACE VIEW "LATAM_V2".vw_user_summary AS
SELECT u.user_id                                            AS id,
       u.user_email::varchar(255)                           AS username,
       u.user_name::varchar(255)                            AS name,
       u.user_email::varchar(255)                           AS email,
       coalesce(u.user_type, 'User')::varchar(20)           AS role,
       (CASE WHEN u.is_active THEN 'Active' ELSE 'Suspended' END)::varchar(20) AS status,
       'AD'::varchar(20)                                    AS auth_provider,
       nullif(concat_ws(',',
                  CASE WHEN u.has_gpp_access    THEN "LATAM_V2".ufn_module_slug('GP') END,
                  CASE WHEN u.has_sjo_access    THEN "LATAM_V2".ufn_module_slug('SJO') END,
                  CASE WHEN u.has_rospbu_access THEN "LATAM_V2".ufn_module_slug('ROSPBU') END), '') AS assigned_apps,
       NULL::varchar(255)                                   AS password_hash,
       t.team_id,
       t.team_name::varchar(255)                            AS team_name,
       u.alias,
       u.preferred_language,
       u.preferred_view,
       u.is_active,
       u.has_gpp_access,
       u.has_sjo_access,
       u.has_rospbu_access,
       u.app_created_at
FROM "LATAM_V2".application_user u
LEFT JOIN LATERAL (
    SELECT tm.team_id, tm.team_name
    FROM "LATAM_V2".team_user_mapping m
    JOIN "LATAM_V2".team_master tm ON tm.team_id = m.team_id AND tm.app_deleted_at IS NULL
    JOIN "LATAM_V2".application_master a ON a.app_id = m.app_id
    WHERE m.user_id = u.user_id AND m.app_deleted_at IS NULL
    ORDER BY m.app_created_at DESC NULLS LAST,
             CASE upper(a.app_code) WHEN 'GP' THEN 1 WHEN 'SJO' THEN 2 WHEN 'ROSPBU' THEN 3 ELSE 4 END,
             m.team_user_id
    LIMIT 1
) t ON true
WHERE u.app_deleted_at IS NULL;
