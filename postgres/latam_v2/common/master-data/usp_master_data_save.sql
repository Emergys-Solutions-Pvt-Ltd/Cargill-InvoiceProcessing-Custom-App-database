-- =====================================================================
-- "LATAM_V2".usp_master_data_save - create (p_id NULL) or update a Configuration list item
-- (port of app.usp_master_data_save). The backend's "Delete" sends the row back with p_is_active = false.
--   countries / business-units / erp-systems / currencies: code + name + is_active.
--   teams:    p_parent_id = application app_id (required); code made from the name when empty
--             (upper-case, non-alphanumerics -> '_'); name unique per application; a team that has (or had)
--             members cannot move to another application.
--   statuses: p_parent_id = application app_id (required); new values go to the app's invoice status picklist
--             with admin_added_flag = true, source_basis = 'ADMIN_ADDED'; values from Salesforce
--             (admin_added_flag = false) are read-only; p_sort_order > 0 = display_order (must be free),
--             otherwise new values go last and updated ones keep their place.
--   Not stored (no column): p_description, p_color, p_sort_order (except statuses).
-- Request:  p_entity, p_id, p_code, p_name, p_description, p_parent_id, p_color, p_sort_order, p_is_active
-- Response: "LATAM_V2".udt_master_data_result
-- Errors:   CA400 missing / invalid field, read-only list or value; CA404 unknown list / item; CA409 duplicate
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_master_data_save(
    p_entity      text,
    p_id          uuid    DEFAULT NULL,
    p_code        text    DEFAULT NULL,
    p_name        text    DEFAULT NULL,
    p_description text    DEFAULT NULL,
    p_parent_id   uuid    DEFAULT NULL,
    p_color       text    DEFAULT NULL,
    p_sort_order  integer DEFAULT 0,
    p_is_active   boolean DEFAULT true
)
RETURNS "LATAM_V2".udt_master_data_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_def         "LATAM_V2".udt_master_data_entity_result;
    v_code        text := nullif(btrim(p_code), '');
    v_name        text := nullif(btrim(p_name), '');
    v_active      boolean := coalesce(p_is_active, true);
    v_actor       text := coalesce("LATAM_V2".ufn_current_user_id()::text, current_user);
    v_table       text;
    v_id_col      text;
    v_code_col    text;
    v_name_col    text;
    v_exists      boolean;
    v_id          uuid;
    v_picklist    uuid;
    v_old         "LATAM_V2".picklist_value_master;
    v_order       integer;
    v_old_app     uuid;
    v_result      "LATAM_V2".udt_master_data_result;
BEGIN
    SELECT * INTO v_def FROM "LATAM_V2".ufn_master_data_entity_defs() e WHERE e.entity = p_entity;
    IF v_def.entity IS NULL THEN
        RAISE EXCEPTION 'Unknown configuration list ''%''', p_entity USING ERRCODE = 'CA404';
    END IF;
    IF p_entity = 'applications' THEN
        RAISE EXCEPTION 'Applications cannot be changed here.' USING ERRCODE = 'CA400';
    END IF;
    IF v_name IS NULL THEN
        RAISE EXCEPTION '% name is required.', v_def.label USING ERRCODE = 'CA400';
    END IF;
    IF v_def.code_required AND v_code IS NULL THEN
        RAISE EXCEPTION '% code is required.', v_def.label USING ERRCODE = 'CA400';
    END IF;
    IF v_def.parent_entity IS NOT NULL THEN
        IF p_parent_id IS NULL THEN
            RAISE EXCEPTION 'Application is required for a %.', lower(v_def.label) USING ERRCODE = 'CA400';
        END IF;
        IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_master WHERE app_id = p_parent_id AND app_deleted_at IS NULL) THEN
            RAISE EXCEPTION 'Selected application does not exist.' USING ERRCODE = 'CA400';
        END IF;
    END IF;

    BEGIN
        IF p_entity IN ('countries', 'business-units', 'erp-systems', 'currencies') THEN
            SELECT t, i, c, n INTO v_table, v_id_col, v_code_col, v_name_col
            FROM (VALUES ('countries',      'country_master',       'country_id',       'country_code',       'country_name'),
                         ('business-units', 'business_unit_master', 'business_unit_id', 'business_unit_code', 'business_unit_name'),
                         ('erp-systems',    'erp_master',           'erp_id',           'erp_code',           'erp_name'),
                         ('currencies',     'currency_master',      'currency_id',      'currency_code',      'currency_name')
                 ) AS m(e, t, i, c, n)
            WHERE m.e = p_entity;

            EXECUTE format('SELECT EXISTS (SELECT 1 FROM "LATAM_V2".%I WHERE app_deleted_at IS NULL '
                           || 'AND (lower(%I) = lower($1) OR lower(%I) = lower($2)) AND %I IS DISTINCT FROM $3)',
                           v_table, v_name_col, v_code_col, v_id_col)
                INTO v_exists USING v_name, v_code, p_id;
            IF v_exists THEN
                RAISE unique_violation;
            END IF;

            IF p_id IS NULL THEN
                EXECUTE format('INSERT INTO "LATAM_V2".%I (%I, %I, is_active, app_created_by) VALUES ($1, $2, $3, $4) RETURNING %I',
                               v_table, v_code_col, v_name_col, v_id_col)
                    INTO v_id USING v_code, v_name, v_active, v_actor;
            ELSE
                EXECUTE format('UPDATE "LATAM_V2".%I SET %I = $1, %I = $2, is_active = $3 '
                               || 'WHERE %I = $4 AND app_deleted_at IS NULL RETURNING %I',
                               v_table, v_code_col, v_name_col, v_id_col, v_id_col)
                    INTO v_id USING v_code, v_name, v_active, p_id;
            END IF;

        ELSIF p_entity = 'teams' THEN
            v_code := coalesce(v_code, nullif(btrim(upper(regexp_replace(v_name, '[^A-Za-z0-9]+', '_', 'g')), '_'), ''), v_name);
            IF EXISTS (SELECT 1 FROM "LATAM_V2".team_master
                       WHERE app_id = p_parent_id AND app_deleted_at IS NULL
                         AND (lower(team_name) = lower(v_name) OR lower(team_code) = lower(v_code))
                         AND team_id IS DISTINCT FROM p_id) THEN
                RAISE unique_violation;
            END IF;
            IF p_id IS NULL THEN
                INSERT INTO "LATAM_V2".team_master (app_id, team_code, team_name, is_active, app_created_by)
                VALUES (p_parent_id, v_code, v_name, v_active, v_actor)
                RETURNING team_id INTO v_id;
            ELSE
                SELECT app_id INTO v_old_app FROM "LATAM_V2".team_master WHERE team_id = p_id AND app_deleted_at IS NULL;
                IF v_old_app IS NOT NULL AND v_old_app <> p_parent_id
                   AND EXISTS (SELECT 1 FROM "LATAM_V2".team_user_mapping WHERE team_id = p_id) THEN
                    RAISE EXCEPTION 'A team with members cannot be moved to another application.' USING ERRCODE = 'CA400';
                END IF;
                UPDATE "LATAM_V2".team_master
                   SET app_id = p_parent_id, team_code = v_code, team_name = v_name, is_active = v_active
                 WHERE team_id = p_id AND app_deleted_at IS NULL
                RETURNING team_id INTO v_id;
            END IF;

        ELSE  -- statuses
            v_picklist := "LATAM_V2".ufn_invoice_picklist_id(
                p_parent_id, "LATAM_V2".ufn_status_field((SELECT app_code FROM "LATAM_V2".application_master WHERE app_id = p_parent_id)));
            IF v_picklist IS NULL THEN
                RAISE EXCEPTION 'The selected application has no status list.' USING ERRCODE = 'CA400';
            END IF;
            IF p_id IS NOT NULL THEN
                SELECT v.* INTO v_old FROM "LATAM_V2".picklist_value_master v
                WHERE v.picklist_value_id = p_id AND v.app_deleted_at IS NULL
                  AND v.picklist_id IN (SELECT "LATAM_V2".ufn_invoice_picklist_id(a.app_id, "LATAM_V2".ufn_status_field(a.app_code))
                                        FROM "LATAM_V2".application_master a);
                IF v_old.picklist_value_id IS NULL THEN
                    RAISE EXCEPTION '% not found.', v_def.label USING ERRCODE = 'CA404';
                END IF;
                IF NOT v_old.admin_added_flag THEN
                    RAISE EXCEPTION 'Statuses that come from Salesforce cannot be changed.' USING ERRCODE = 'CA400';
                END IF;
                IF v_old.picklist_id <> v_picklist THEN
                    RAISE EXCEPTION 'A status cannot be moved to another application.' USING ERRCODE = 'CA400';
                END IF;
            END IF;
            IF EXISTS (SELECT 1 FROM "LATAM_V2".picklist_value_master
                       WHERE picklist_id = v_picklist AND app_deleted_at IS NULL
                         AND (lower(value_code) = lower(v_code) OR lower(value_label) = lower(v_name))
                         AND picklist_value_id IS DISTINCT FROM p_id) THEN
                RAISE unique_violation;
            END IF;
            IF coalesce(p_sort_order, 0) > 0 THEN
                IF EXISTS (SELECT 1 FROM "LATAM_V2".picklist_value_master
                           WHERE picklist_id = v_picklist AND display_order = p_sort_order
                             AND picklist_value_id IS DISTINCT FROM p_id) THEN
                    RAISE EXCEPTION 'Another status already uses sort order %.', p_sort_order USING ERRCODE = 'CA409';
                END IF;
                v_order := p_sort_order;
            ELSIF p_id IS NOT NULL THEN
                v_order := v_old.display_order;
            ELSE
                SELECT coalesce(max(display_order), 0) + 1 INTO v_order
                FROM "LATAM_V2".picklist_value_master WHERE picklist_id = v_picklist;
            END IF;

            IF p_id IS NULL THEN
                INSERT INTO "LATAM_V2".picklist_value_master
                       (app_id, picklist_id, value_code, value_label, display_order, is_active, admin_added_flag,
                        source_basis, app_created_by)
                VALUES (p_parent_id, v_picklist, v_code, v_name, v_order, v_active, true, 'ADMIN_ADDED', v_actor)
                RETURNING picklist_value_id INTO v_id;
            ELSE
                UPDATE "LATAM_V2".picklist_value_master
                   SET value_code = v_code, value_label = v_name, display_order = v_order, is_active = v_active
                 WHERE picklist_value_id = p_id
                RETURNING picklist_value_id INTO v_id;
            END IF;
        END IF;
    EXCEPTION
        WHEN unique_violation THEN
            RAISE EXCEPTION 'A % with the same code or name already exists.', lower(v_def.label) USING ERRCODE = 'CA409';
        WHEN string_data_right_truncation THEN
            RAISE EXCEPTION 'A value is too long for this field.' USING ERRCODE = 'CA400';
        WHEN check_violation THEN
            RAISE EXCEPTION '% code and name cannot be blank.', v_def.label USING ERRCODE = 'CA400';
    END;

    IF v_id IS NULL THEN
        RAISE EXCEPTION '% not found.', v_def.label USING ERRCODE = 'CA404';
    END IF;

    SELECT * INTO v_result FROM "LATAM_V2".ufn_master_data_rows(p_entity) b WHERE b.id = v_id;
    RETURN v_result;
END;
$$;
