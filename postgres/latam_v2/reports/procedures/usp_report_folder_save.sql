-- =====================================================================
-- "LATAM_V2".usp_report_folder_save - creates or changes a report folder of the module's application (Admin users only)
-- Request:  p_module_id, p_user_id (must have role Admin),
--           p_folder  { "id"?: uuid (change), "name", "description"?, "sortOrder"?,
--                       "shares"?: [{ "type": "APP_USERS"|"TEAM"|"USER", "teamId"?, "userId"?, "access": "VIEW"|"EDIT" }] }
--                     shares given = replace all shares of the folder; omitted = unchanged (a new folder with none: nobody
--                     but Admins and its creator can use it)
-- Response: "LATAM_V2".udt_report_folder_result
-- Errors:   CA400 blank name, bad share, CA404 unknown module / folder, CA409 not an Admin, name already used in the application
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_folder_save(p_module_id uuid, p_user_id uuid, p_folder jsonb)
RETURNS "LATAM_V2".udt_report_folder_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app    uuid;
    v_id     uuid;
    v_name   text := btrim(coalesce(p_folder->>'name', ''));
    v_share  jsonb;
    v_result "LATAM_V2".udt_report_folder_result;
BEGIN
    SELECT m.application_id INTO v_app FROM app.app_modules m WHERE m.id = p_module_id;
    IF v_app IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM app_auth.users WHERE id = p_user_id AND role = 'Admin') THEN
        RAISE EXCEPTION 'Only Admin users can manage report folders.' USING ERRCODE = 'CA409';
    END IF;
    IF p_folder IS NULL OR jsonb_typeof(p_folder) <> 'object' THEN
        RAISE EXCEPTION 'The folder must be an object.' USING ERRCODE = 'CA400';
    END IF;
    IF v_name = '' OR length(v_name) > 200 OR length(coalesce(p_folder->>'description', '')) > 1000 THEN
        RAISE EXCEPTION 'Folder name is required (200 characters) and the description is limited to 1000.' USING ERRCODE = 'CA400';
    END IF;
    IF p_folder ? 'shares' AND jsonb_typeof(p_folder->'shares') NOT IN ('array', 'null') THEN
        RAISE EXCEPTION 'Shares must be a list.' USING ERRCODE = 'CA400';
    END IF;

    IF nullif(p_folder->>'id', '') IS NOT NULL THEN
        v_id := (p_folder->>'id')::uuid;
        IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE id = v_id AND application_id = v_app) THEN
            RAISE EXCEPTION 'Report folder not found.' USING ERRCODE = 'CA404';
        END IF;
        IF EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_app AND lower(name) = lower(v_name) AND id <> v_id) THEN
            RAISE EXCEPTION 'A folder named ''%'' already exists', v_name USING ERRCODE = 'CA409';
        END IF;
        UPDATE "LATAM_V2".report_folders
        SET name = v_name, description = nullif(btrim(p_folder->>'description'), ''),
            sort_order = coalesce((p_folder->>'sortOrder')::integer, sort_order), updated_at = now()
        WHERE id = v_id;
    ELSE
        IF EXISTS (SELECT 1 FROM "LATAM_V2".report_folders WHERE application_id = v_app AND lower(name) = lower(v_name)) THEN
            RAISE EXCEPTION 'A folder named ''%'' already exists', v_name USING ERRCODE = 'CA409';
        END IF;
        INSERT INTO "LATAM_V2".report_folders (application_id, name, description, sort_order, created_by)
        VALUES (v_app, v_name, nullif(btrim(p_folder->>'description'), ''), coalesce((p_folder->>'sortOrder')::integer, 100), p_user_id)
        RETURNING id INTO v_id;
    END IF;

    IF jsonb_typeof(p_folder->'shares') = 'array' THEN
        DELETE FROM "LATAM_V2".report_folder_shares WHERE folder_id = v_id;
        FOR v_share IN SELECT jsonb_array_elements(p_folder->'shares') LOOP
            BEGIN
                INSERT INTO "LATAM_V2".report_folder_shares (folder_id, subject_type, team_id, user_id, access)
                VALUES (v_id, upper(coalesce(v_share->>'type', '')), nullif(v_share->>'teamId', '')::uuid,
                        nullif(v_share->>'userId', '')::uuid, upper(coalesce(v_share->>'access', 'VIEW')))
                ON CONFLICT DO NOTHING;
            EXCEPTION WHEN check_violation OR foreign_key_violation OR invalid_text_representation THEN
                RAISE EXCEPTION 'Invalid folder share %.', v_share::text USING ERRCODE = 'CA400';
            END;
        END LOOP;
    END IF;

    SELECT * INTO v_result FROM "LATAM_V2".usp_report_folder_list(p_module_id, p_user_id) r WHERE r.id = v_id;
    RETURN v_result;
END;
$$;
