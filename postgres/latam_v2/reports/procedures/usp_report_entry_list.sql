-- =====================================================================
-- "LATAM_V2".usp_report_entry_list - what the app's "Report" button offers this user (F13)
-- GP: the "Select Report Type" choices Invoice / PO / History, each opening one report; ROSPBU / SJO: the folder(s) whose
-- reports are listed. All of it is data (report_entry_options / _targets / report_user_groups), not code:
--   a choice is shown when the user is in ANY of its visible_to_group_codes (NULL = every user);
--   its report is the first target (lowest priority) whose requires_group_codes the user is ALL in;
--   the report is found by report_id, else by report_name among the reports of the application the user can see.
-- GP rule (Malt, as in Salesforce): a user who is in the groups MALT and BU gets the Boortmalt Invoice / PO reports, others the
--   standard ones; History is the same for everyone; a user in no GP team (not in HAS_TEAM) only sees Invoice.
-- Request:  p_module_id, p_user_id
-- Response: SETOF "LATAM_V2".udt_report_entry_result ordered by sort_order
-- Errors:   CA404 unknown module
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_entry_list(p_module_id uuid, p_user_id uuid)
RETURNS SETOF "LATAM_V2".udt_report_entry_result
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_app    uuid;
    v_groups text[];
BEGIN
    SELECT m.application_id INTO v_app FROM app.app_modules m WHERE m.id = p_module_id;
    IF v_app IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    v_groups := "LATAM_V2".ufn_report_user_groups(v_app, p_user_id);

    RETURN QUERY
    SELECT upper(o.entry_key)::text, o.label::text,
           CASE WHEN o.folder_id IS NOT NULL THEN 'FOLDER' ELSE 'REPORT' END,
           t.report_id, t.report_name, o.folder_id, o.sort_order
    FROM "LATAM_V2".report_entry_options o
    LEFT JOIN LATERAL (
        SELECT coalesce(tg.report_id,
                        (SELECT r.id FROM "LATAM_V2".reports r
                         JOIN app.app_modules rm ON rm.id = r.module_id
                         WHERE rm.application_id = v_app AND lower(r.name) = lower(tg.report_name)
                           AND (r.is_public OR r.created_by = p_user_id
                                OR "LATAM_V2".ufn_report_folder_access(r.folder_id, p_user_id) IS NOT NULL)
                         ORDER BY (r.module_id = p_module_id) DESC, r.created_at
                         LIMIT 1)) AS report_id,
               coalesce(tg.report_name::text, (SELECT r2.name::text FROM "LATAM_V2".reports r2 WHERE r2.id = tg.report_id)) AS report_name
        FROM "LATAM_V2".report_entry_targets tg
        WHERE tg.option_id = o.id
          AND tg.requires_group_codes <@ v_groups
        ORDER BY tg.priority
        LIMIT 1
    ) t ON o.folder_id IS NULL
    WHERE o.application_id = v_app AND o.is_active
      AND (o.visible_to_group_codes IS NULL OR o.visible_to_group_codes && v_groups)
      AND (o.folder_id IS NOT NULL OR t.report_name IS NOT NULL)
      AND (o.folder_id IS NULL OR "LATAM_V2".ufn_report_folder_access(o.folder_id, p_user_id) IS NOT NULL)
    ORDER BY o.sort_order, o.entry_key;
END;
$$;
