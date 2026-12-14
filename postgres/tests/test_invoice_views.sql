-- =====================================================================
-- Database tests for the invoice list views and the user preferences ("LATAM_V2".invoice_views,
-- "LATAM_V2".usp_invoice_view_list / _create / _update / _delete / _run, app_auth.usp_user_preferences_get / _update,
-- the "search" key of "LATAM_V2".ufn_report_build).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f database/postgres/tests/test_invoice_views.sql
-- Each block uses ASSERT; the first failure aborts the script with a message.
-- Needs the users admin / GP and the modules GP / sjo (seed.sql); works with any invoice data.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
DECLARE
    v_module   uuid := (SELECT id FROM app.app_modules WHERE slug = 'GP');
    v_sjo      uuid := (SELECT id FROM app.app_modules WHERE slug = 'sjo');
    v_admin    uuid := (SELECT id FROM app_auth.users WHERE username = 'admin');
    v_user     uuid := (SELECT id FROM app_auth.users WHERE username = 'GP');
    v_pub      "LATAM_V2".udt_invoice_view_result;
    v_priv     "LATAM_V2".udt_invoice_view_result;
    v_v        "LATAM_V2".udt_invoice_view_result;
    v_run      "LATAM_V2".udt_report_run_result;
    v_prefs    jsonb;
    v_names    text[];
    v_code     text;
    v_total    integer;
    v_n        integer;
BEGIN
    ASSERT v_module IS NOT NULL AND v_sjo IS NOT NULL AND v_admin IS NOT NULL AND v_user IS NOT NULL,
        'seed data missing (run seed.sql first)';

    -- ---------------------------------------------------------------- create
    v_pub := "LATAM_V2".usp_invoice_view_create(v_module, v_admin, '  ZZ Public view ', true,
        '{"columns":["status","vendor_name","invoice_code"],"filters":[{"field":"status","operator":"equals","value":"Pending"}],"search":"x"}');
    ASSERT v_pub.name = 'ZZ Public view' AND v_pub.is_public AND v_pub.is_owner, 'create: name / flags';
    ASSERT v_pub.definition->'columns' = '["invoice_code","status","vendor_name"]'::jsonb, 'create: invoice_code moved first';
    ASSERT NOT v_pub.definition ? 'search', 'create: search not stored';
    ASSERT v_pub.created_by_name = (SELECT name FROM app_auth.users WHERE id = v_admin), 'create: creator name';

    v_priv := "LATAM_V2".usp_invoice_view_create(v_module, v_user, 'ZZ Private view', false, '{"columns":["vendor_name"],"show":"mine"}');
    ASSERT v_priv.definition->'columns' = '["invoice_code","vendor_name"]'::jsonb, 'create: invoice_code added';

    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, '  ', false, '{"columns":["status"]}'); ASSERT false, 'blank name accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, repeat('x', 101), false, '{"columns":["status"]}'); ASSERT false, 'long name accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, 'ZZ x', false, '{"columns":["status"],"groupBy":"status"}'); ASSERT false, 'grouping accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, 'ZZ x', false, '{"columns":["no_such_field"]}'); ASSERT false, 'unknown column accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, 'ZZ x', false, '{"columns":["status"],"filters":[{"field":"status","operator":"drop","value":"x"}]}'); ASSERT false, 'bad operator accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(gen_random_uuid(), v_user, 'ZZ x', false, '{"columns":["status"]}'); ASSERT false, 'unknown module accepted';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_user, 'zz private VIEW', false, '{"columns":["status"]}'); ASSERT false, 'duplicate name accepted';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    PERFORM "LATAM_V2".usp_invoice_view_create(v_module, v_admin, 'ZZ Private view', false, '{"columns":["status"]}');   -- same name, other user
    PERFORM "LATAM_V2".usp_invoice_view_create(v_sjo, v_user, 'ZZ Private view', false, '{"columns":["ab_name"]}');      -- same name, other module

    -- ---------------------------------------------------------------- list
    SELECT array_agg(name ORDER BY n) INTO v_names
    FROM "LATAM_V2".usp_invoice_view_list(v_module, v_user) WITH ORDINALITY AS t(id, name, is_public, is_owner, definition, cb, cbn, ca, ua, n)
    WHERE name LIKE 'ZZ %' OR id IS NULL;
    ASSERT v_names[1] = 'All Invoices', 'list: built-in first';
    ASSERT v_names[2] = 'ZZ Private view' AND v_names[3] = 'ZZ Public view' AND array_length(v_names, 1) = 3,
        'list: own views first, public of others next, private of others hidden: ' || array_to_string(v_names, ', ');
    SELECT count(*) INTO v_n FROM "LATAM_V2".usp_invoice_view_list(v_module, v_user) WHERE id IS NULL AND definition->'columns' ? 'invoice_code';
    ASSERT v_n = 1, 'list: built-in definition';
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_list(gen_random_uuid(), v_user); ASSERT false, 'list: unknown module accepted';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    -- ---------------------------------------------------------------- update
    v_v := "LATAM_V2".usp_invoice_view_update(v_module, v_priv.id, v_user, 'ZZ Private renamed', true, '{"columns":["status","amount"]}');
    ASSERT v_v.name = 'ZZ Private renamed' AND v_v.is_public AND v_v.definition->'columns' = '["invoice_code","status","amount"]'::jsonb, 'update: values';
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_update(v_module, v_pub.id, v_user, 'ZZ hijack', true, '{"columns":["status"]}'); ASSERT false, 'update: other user accepted';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_update(v_sjo, v_priv.id, v_user, 'ZZ x', true, '{"columns":["status"]}'); ASSERT false, 'update: wrong module accepted';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    v_v := "LATAM_V2".usp_invoice_view_update(v_module, v_priv.id, v_user, 'ZZ Private view', false, '{"columns":["vendor_name"],"show":"mine"}');

    -- ---------------------------------------------------------------- run
    SELECT count(*) INTO v_total FROM gpp.vw_invoice_summary WHERE module_id = v_module;
    v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, NULL, NULL, NULL, 1, 200);
    ASSERT v_run.total_items = v_total, 'run built-in: every invoice of the module';
    ASSERT v_run.columns->0->>'key' = 'invoice_code', 'run: invoice_code first';

    v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, v_pub.id, NULL, NULL, NULL, 1, 200);
    SELECT count(*) INTO v_n FROM gpp.vw_invoice_summary WHERE module_id = v_module AND status = 'Pending';
    ASSERT v_run.total_items = v_n, 'run view: filter applied';

    v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, v_priv.id, NULL, NULL, NULL, 1, 200);
    SELECT count(*) INTO v_n FROM gpp.gpp_invoices WHERE module_id = v_module AND assigned_user_id = v_user;
    ASSERT v_run.total_items = v_n, 'run view: show mine';

    SELECT invoice_code INTO v_code FROM gpp.vw_invoice_summary WHERE module_id = v_module ORDER BY invoice_code LIMIT 1;
    IF v_code IS NOT NULL THEN
        v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, lower(v_code), NULL, NULL, 1, 10);
        ASSERT v_run.total_items >= 1 AND v_run.rows @> jsonb_build_array(jsonb_build_object('invoice_code', v_code)), 'run: search by invoice id';
        v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, 'zz-no-such-text-%_\', NULL, NULL, 1, 10);
        ASSERT v_run.total_items = 0, 'run: search with LIKE characters matches literally';
        v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, NULL, 'invoice_code', 'asc', 1, 1);
        ASSERT v_run.rows->0->>'invoice_code' = v_code, 'run: sort override';
    END IF;
    v_run := "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, '''; DROP TABLE "LATAM_V2".invoice_views; --', NULL, NULL, 1, 10);
    ASSERT to_regclass('"LATAM_V2".invoice_views') IS NOT NULL, 'run: search is not SQL';

    BEGIN PERFORM "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, NULL, 'no_such_field', 'asc', 1, 10); ASSERT false, 'run: unknown sort accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, NULL, 'status', 'sideways', 1, 10); ASSERT false, 'run: bad direction accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, NULL, NULL, NULL, 1, 201); ASSERT false, 'run: page size 201 accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_run(v_module, v_admin, v_priv.id, NULL, NULL, NULL, 1, 10); ASSERT false, 'run: private view of another user';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_run(v_module, v_user, NULL, repeat('x', 201), NULL, NULL, 1, 10); ASSERT false, 'run: long search accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    PERFORM "LATAM_V2".usp_invoice_view_run(v_sjo, v_user, NULL, 'a', NULL, NULL, 1, 10);   -- SJO built-in (app fields) runs

    -- every seeded / saved view still runs
    FOR v_v IN SELECT ("LATAM_V2".ufn_invoice_view_row(v.module_id, v.id, v.created_by)).* FROM "LATAM_V2".invoice_views v LOOP
        PERFORM "LATAM_V2".usp_invoice_view_run((SELECT module_id FROM "LATAM_V2".invoice_views WHERE id = v_v.id), v_v.created_by_id, v_v.id, NULL, NULL, NULL, 1, 10);
    END LOOP;

    -- ---------------------------------------------------------------- preferences
    UPDATE app_auth.users SET preferences = '{}' WHERE id = v_user;
    ASSERT (app_auth.usp_user_preferences_get(v_user)).preferences = '{}'::jsonb, 'prefs: empty';
    v_prefs := (app_auth.usp_user_preferences_update(v_user, '{"language":"es"}')).preferences;
    ASSERT v_prefs = '{"language":"es"}'::jsonb, 'prefs: language';
    v_prefs := (app_auth.usp_user_preferences_update(v_user, jsonb_build_object('defaultViews', jsonb_build_object('GP', upper(v_pub.id::text), 'sjo', v_priv.id)))).preferences;
    ASSERT v_prefs->>'language' = 'es' AND v_prefs->'defaultViews'->>'GP' = v_pub.id::text AND v_prefs->'defaultViews' ? 'sjo', 'prefs: views merged, language kept';
    v_prefs := (app_auth.usp_user_preferences_update(v_user, '{"defaultViews":{"sjo":null}}')).preferences;
    ASSERT NOT v_prefs->'defaultViews' ? 'sjo' AND v_prefs->'defaultViews' ? 'GP', 'prefs: null forgets one app';
    ASSERT (app_auth.usp_user_preferences_get(v_user)).preferences = v_prefs, 'prefs: stored';

    BEGIN PERFORM app_auth.usp_user_preferences_update(v_user, '{"language":"fr"}'); ASSERT false, 'prefs: bad language accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM app_auth.usp_user_preferences_update(v_user, '{"theme":"dark"}'); ASSERT false, 'prefs: unknown key accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM app_auth.usp_user_preferences_update(v_user, '{"defaultViews":{"XX":null}}'); ASSERT false, 'prefs: unknown module accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM app_auth.usp_user_preferences_update(v_user, '{"defaultViews":{"GP":"not-a-uuid"}}'); ASSERT false, 'prefs: bad view id accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM app_auth.usp_user_preferences_update(v_user, '["es"]'); ASSERT false, 'prefs: array accepted';
    EXCEPTION WHEN SQLSTATE 'CA400' THEN NULL; END;
    BEGIN PERFORM app_auth.usp_user_preferences_get(gen_random_uuid()); ASSERT false, 'prefs: unknown user accepted';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    -- ---------------------------------------------------------------- delete
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_delete(v_module, v_pub.id, v_user); ASSERT false, 'delete: other user accepted';
    EXCEPTION WHEN SQLSTATE 'CA409' THEN NULL; END;
    ASSERT ("LATAM_V2".usp_invoice_view_delete(v_module, v_pub.id, v_admin)).rows_affected = 1, 'delete: row count';
    ASSERT NOT EXISTS (SELECT 1 FROM "LATAM_V2".invoice_views WHERE id = v_pub.id), 'delete: gone';
    ASSERT NOT (app_auth.usp_user_preferences_get(v_user)).preferences->'defaultViews' ? 'GP', 'delete: cleared from preferences';
    BEGIN PERFORM "LATAM_V2".usp_invoice_view_delete(v_module, v_pub.id, v_admin); ASSERT false, 'delete: twice';
    EXCEPTION WHEN SQLSTATE 'CA404' THEN NULL; END;

    RAISE NOTICE 'test_invoice_views: all assertions passed';
END;
$$;

ROLLBACK;
