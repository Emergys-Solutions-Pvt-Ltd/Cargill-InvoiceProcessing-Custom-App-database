-- =====================================================================
-- Report builder reference data (insert-only, re-runnable; admin edits survive a re-deploy).
-- Per app: one report folder shared (View) with every user of the app; GP: the report user groups and the "Report" entry
-- choices (Invoice / PO / History, Malt rule); ROSPBU / SJO: an entry that lists the folder's reports.
-- Report NAMES only (the reports themselves are created through the report builder UI): no Salesforce ids, user names or e-mails.
-- Skipped for an application that does not exist yet (fresh database: deploy, seed, deploy).
-- Malt rule (GP-R0204, BMCRF_GPViewInvoicesController): Malt user AND BU user -> the "(BU Boortmalt)" Invoice / PO reports.
--   BU user = member of one of 7 GP teams (rules below). Malt user = Salesforce ROLE name contains "Malt": our users have no
--   such role, so the group MALT has NO rule yet: add USER (or TEAM) rules to "LATAM_V2".report_user_group_rules.
-- =====================================================================
DO $$
DECLARE
    v_app     record;
    v_folder  uuid;
    v_group   uuid;
    v_opt     uuid;
    v_team    text;
BEGIN
    FOR v_app IN SELECT a.id, a.code, a.db_schema FROM app.applications a WHERE a.db_schema IN ('gpp', 'sjo', 'rospbu') LOOP
        -- folder + View for all users of the app
        INSERT INTO "LATAM_V2".report_folders (application_id, name, description, sort_order)
        VALUES (v_app.id, upper(v_app.code) || ' Reports', 'Reports of the ' || upper(v_app.code) || ' application', 10)
        ON CONFLICT (application_id, lower(name)) DO NOTHING;
        SELECT f.id INTO v_folder FROM "LATAM_V2".report_folders f
        WHERE f.application_id = v_app.id AND lower(f.name) = lower(upper(v_app.code) || ' Reports');
        INSERT INTO "LATAM_V2".report_folder_shares (folder_id, subject_type, access)
        SELECT v_folder, 'APP_USERS', 'VIEW'
        WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_folder_shares s WHERE s.folder_id = v_folder AND s.subject_type = 'APP_USERS');

        IF v_app.db_schema = 'gpp' THEN
            -- groups
            INSERT INTO "LATAM_V2".report_user_groups (application_id, code, name, description) VALUES
                (v_app.id, 'HAS_TEAM', 'GP team member', 'Member of any GP team (Salesforce: not the "No" user)'),
                (v_app.id, 'BU',       'BU user',        'Member of one of the 7 BU teams of GP-R0204'),
                (v_app.id, 'MALT',     'Malt user',      'Salesforce role name contains Malt; add USER / TEAM rules')
            ON CONFLICT (application_id, lower(code)) DO NOTHING;
            SELECT g.id INTO v_group FROM "LATAM_V2".report_user_groups g WHERE g.application_id = v_app.id AND upper(g.code) = 'HAS_TEAM';
            INSERT INTO "LATAM_V2".report_user_group_rules (group_id, rule_kind)
            SELECT v_group, 'ANY_TEAM' WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_user_group_rules r WHERE r.group_id = v_group);
            SELECT g.id INTO v_group FROM "LATAM_V2".report_user_groups g WHERE g.application_id = v_app.id AND upper(g.code) = 'BU';
            FOREACH v_team IN ARRAY ARRAY['GP BU PO Entry Team', 'GP Administrative Team', 'GP BU Employee Approver', 'GP BU Approver Team',
                                          'GP Commercial Team', 'GP Associator Team', 'GP BU Exception Team'] LOOP
                INSERT INTO "LATAM_V2".report_user_group_rules (group_id, rule_kind, team_id)
                SELECT v_group, 'TEAM', t.id FROM app.teams t WHERE t.name = v_team
                ON CONFLICT DO NOTHING;
            END LOOP;

            -- entry choices
            INSERT INTO "LATAM_V2".report_entry_options (application_id, entry_key, label, sort_order, visible_to_group_codes) VALUES
                (v_app.id, 'INVOICE', 'Invoice', 10, NULL),
                (v_app.id, 'PO',      'PO',      20, ARRAY['HAS_TEAM']),
                (v_app.id, 'HISTORY', 'History', 30, ARRAY['HAS_TEAM'])
            ON CONFLICT (application_id, upper(entry_key)) DO NOTHING;
            INSERT INTO "LATAM_V2".report_entry_targets (option_id, priority, requires_group_codes, report_name)
            SELECT o.id, x.priority, x.req, x.rname
            FROM (VALUES
                ('INVOICE', 10,  ARRAY['MALT', 'BU'], 'Invoice Processing (BU Boortmalt)'),
                ('INVOICE', 100, ARRAY[]::text[],     'Internos'),
                ('PO',      10,  ARRAY['MALT', 'BU'], 'PO Report (BU Boortmalt)'),
                ('PO',      100, ARRAY[]::text[],     'PROVIMI PO with Linked Invoice'),
                ('HISTORY', 100, ARRAY[]::text[],     'Invoice History Report')
            ) AS x(ekey, priority, req, rname)
            JOIN "LATAM_V2".report_entry_options o ON o.application_id = v_app.id AND upper(o.entry_key) = x.ekey
            ON CONFLICT (option_id, priority) DO NOTHING;
        ELSE
            INSERT INTO "LATAM_V2".report_entry_options (application_id, entry_key, label, sort_order, folder_id)
            VALUES (v_app.id, 'REPORTS', 'Reports', 10, v_folder)
            ON CONFLICT (application_id, upper(entry_key)) DO NOTHING;
        END IF;
    END LOOP;
END $$;

-- Report builder settings (Salesforce: fiscal year start + week start by locale). Insert-only: an Admin's change survives a re-deploy.
INSERT INTO "LATAM_V2".report_settings (key, value, description) VALUES
    ('fiscal_year_start_month', '1', 'First month (1-12) of the fiscal year; 1 = fiscal year is the calendar year'),
    ('default_week_start',      '1', 'First day of the week (0 = Sunday ... 6) for users without a language preference (1 = Monday)'),
    ('week_start.en',           '0', 'Week start of users with language en (en_US: Sunday)'),
    ('week_start.es',           '1', 'Week start of users with language es (Monday)')
ON CONFLICT (key) DO NOTHING;

-- ROSPBU / SJO: the Salesforce folder ("ROSPBU Invoice Reports" / "SJO Invoice Reports": the reports the "Reports" button lists) is its own folder,
-- viewable by every user of the app. The default folder "<APP> Reports" stays for the other reports. The REPORTS entry points to the Salesforce
-- folder while it still points to the default one (an Admin's change survives a re-deploy).
DO $$
DECLARE
    v_schema text;
    v_app  uuid;
    v_def  uuid;
    v_new  uuid;
    v_name text;
BEGIN
    FOR v_schema, v_name IN VALUES ('rospbu', 'ROSPBU Invoice Reports'), ('sjo', 'SJO Invoice Reports') LOOP
        SELECT a.id INTO v_app FROM app.applications a WHERE a.db_schema = v_schema;
        CONTINUE WHEN v_app IS NULL;
        SELECT f.id INTO v_def FROM "LATAM_V2".report_folders f WHERE f.application_id = v_app AND lower(f.name) = lower(v_schema || ' reports');
        INSERT INTO "LATAM_V2".report_folders (application_id, name, description, sort_order)
        VALUES (v_app, v_name, 'Salesforce folder ' || v_name || ': the reports listed by the ' || upper(v_schema) || ' Reports button', 5)
        ON CONFLICT (application_id, lower(name)) DO NOTHING;
        SELECT f.id INTO v_new FROM "LATAM_V2".report_folders f WHERE f.application_id = v_app AND lower(f.name) = lower(v_name);
        INSERT INTO "LATAM_V2".report_folder_shares (folder_id, subject_type, access)
        SELECT v_new, 'APP_USERS', 'VIEW'
        WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".report_folder_shares s WHERE s.folder_id = v_new AND s.subject_type = 'APP_USERS');
        UPDATE "LATAM_V2".report_entry_options o SET folder_id = v_new
        WHERE o.application_id = v_app AND upper(o.entry_key) = 'REPORTS' AND o.folder_id = v_def;
    END LOOP;
END $$;
