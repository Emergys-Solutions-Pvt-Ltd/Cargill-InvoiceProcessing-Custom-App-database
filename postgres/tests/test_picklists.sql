-- =====================================================================
-- Tests: latam.app_picklist_master / app_picklist_value_master and seed/picklist_reference.sql.
-- Runs in one transaction that is rolled back. LOCAL database only:
--   psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/tests/test_picklists.sql
-- Needs the deploy to have run (tables + seed loaded; applications GP, sjo, rospbu exist).
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;
BEGIN;

DO $$
DECLARE
    v_masters   integer;
    v_values    integer;
    v_app       uuid;
    v_pl        uuid;
    v_pl2       uuid;
    v_state     text;
BEGIN
    -- 1. seed loaded for the three applications
    SELECT count(*) INTO v_masters FROM latam.app_picklist_master;
    SELECT count(*) INTO v_values  FROM latam.app_picklist_value_master;
    ASSERT v_masters >= 83,  format('expected at least 83 picklists, found %s', v_masters);
    ASSERT v_values  >= 1373, format('expected at least 1373 picklist values, found %s', v_values);
    ASSERT (SELECT count(DISTINCT application_id) FROM latam.app_picklist_master) = 3, 'picklists must exist for GP, sjo and rospbu';

    -- 2. no orphan values, and a value always carries its picklist's application
    ASSERT NOT EXISTS (SELECT 1 FROM latam.app_picklist_value_master v
                       LEFT JOIN latam.app_picklist_master p ON p.id = v.picklist_id WHERE p.id IS NULL), 'orphan picklist value';
    ASSERT NOT EXISTS (SELECT 1 FROM latam.app_picklist_value_master v
                       JOIN latam.app_picklist_master p ON p.id = v.picklist_id WHERE p.application_id <> v.application_id),
           'a value belongs to another application than its picklist';
    -- lookup picklists point to another master and have no values of their own
    ASSERT NOT EXISTS (SELECT 1 FROM latam.app_picklist_master p
                       WHERE p.value_source_type = 'LOOKUP_MASTER'
                         AND (p.domain_code IS NULL OR EXISTS (SELECT 1 FROM latam.app_picklist_value_master v WHERE v.picklist_id = p.id))),
           'a LOOKUP_MASTER picklist needs a domain_code and no value rows';

    -- 3. the seed is re-runnable: a second run adds nothing (the \ir below runs before this block's COMMIT-less end)
    -- (checked after this block, see below)

    -- 4. constraints
    SELECT id INTO v_app FROM latam.app_applications WHERE lower(code) = 'gp';
    BEGIN
        INSERT INTO latam.app_picklist_master (application_id, sf_source_object_name, sf_source_field_api_name, sf_field_label, value_source_type, source_basis)
        VALUES (v_app, 'T-Obj', 'T_Field__c', 'T', 'NOT_A_TYPE', 'TEST');
        RAISE EXCEPTION 'a bad value_source_type was accepted';
    EXCEPTION WHEN check_violation THEN NULL; END;

    INSERT INTO latam.app_picklist_master (application_id, sf_source_object_name, sf_source_field_api_name, sf_field_label, value_source_type, source_basis)
    VALUES (v_app, 'T-Obj', 'T_Field__c', 'T', 'ADMIN_MANAGED_PICKLIST', 'TEST') RETURNING id INTO v_pl;
    BEGIN
        INSERT INTO latam.app_picklist_master (application_id, sf_source_object_name, sf_source_field_api_name, sf_field_label, value_source_type, source_basis)
        VALUES (v_app, 'T-Obj', 'T_Field__c', 'T again', 'ADMIN_MANAGED_PICKLIST', 'TEST');
        RAISE EXCEPTION 'a duplicate (application, object, field) was accepted';
    EXCEPTION WHEN unique_violation THEN NULL; END;

    INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
    VALUES (v_app, v_pl, 'A', 'A', 1, 'TEST'), (v_app, v_pl, 'A', 'A', 2, 'TEST');   -- same code twice is allowed (Salesforce data has it)
    BEGIN
        INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
        VALUES (v_app, v_pl, 'B', 'B', 2, 'TEST');
        RAISE EXCEPTION 'a duplicate display_order inside one picklist was accepted';
    EXCEPTION WHEN unique_violation THEN NULL; END;
    BEGIN
        INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
        VALUES (v_app, gen_random_uuid(), 'C', 'C', 1, 'TEST');
        RAISE EXCEPTION 'a value of an unknown picklist was accepted';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;

    -- 5. an application that still has picklists cannot be deleted (RESTRICT)
    INSERT INTO latam.app_applications (code, name) VALUES ('zz_test', 'ZZ test') RETURNING id INTO v_app;
    INSERT INTO latam.app_picklist_master (application_id, sf_source_object_name, sf_source_field_api_name, sf_field_label, value_source_type, source_basis)
    VALUES (v_app, 'T-Obj', 'T_Field__c', 'T', 'ADMIN_MANAGED_PICKLIST', 'TEST') RETURNING id INTO v_pl2;
    INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
    VALUES (v_app, v_pl2, 'X', 'X', 1, 'TEST');
    BEGIN
        DELETE FROM latam.app_applications WHERE id = v_app;
        RAISE EXCEPTION 'an application with picklists was deleted';
    EXCEPTION WHEN foreign_key_violation THEN NULL; END;

    -- 6. deleting a picklist deletes its values (CASCADE)
    DELETE FROM latam.app_picklist_master WHERE id = v_pl2;
    ASSERT NOT EXISTS (SELECT 1 FROM latam.app_picklist_value_master WHERE picklist_id = v_pl2), 'values were not deleted with their picklist';
    DELETE FROM latam.app_applications WHERE id = v_app;   -- now allowed
END $$;

-- 3. (continued) the seed is re-runnable: run it again, row counts must not change
CREATE TEMP TABLE t_pick_before AS
SELECT (SELECT count(*) FROM latam.app_picklist_master) AS m, (SELECT count(*) FROM latam.app_picklist_value_master) AS v;
\ir ../seed/picklist_reference.sql
DO $$
BEGIN
    ASSERT (SELECT m FROM t_pick_before) = (SELECT count(*) FROM latam.app_picklist_master), 'seed re-run added picklists';
    ASSERT (SELECT v FROM t_pick_before) = (SELECT count(*) FROM latam.app_picklist_value_master), 'seed re-run added values';
END $$;

\echo 'test_picklists: OK'
ROLLBACK;
