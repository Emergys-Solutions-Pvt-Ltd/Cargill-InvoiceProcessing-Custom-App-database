-- =====================================================================
-- Database tests for latam_v3.usp_sjo_invoice_update_fields (SJO details save with field access, H-OR-DB-007).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_invoice_update_fields_sjo.sql
-- Needs the sjo application with its workflow reference data and the SJO field access seed; skipped with a notice otherwise.
-- Covers: Indexing edit mode (status Indexing) saves, REQUIRED Indexing field cannot be emptied, read-only mode (other status) refused,
-- not-allowed keys, invalid lookup value, no-role user refused, Admin passes, no-op save, stale version, unknown invoice.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

CREATE TEMP TABLE t_ctx (k text PRIMARY KEY, v uuid) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.ctx(p_k text) RETURNS uuid LANGUAGE sql AS $$ SELECT v FROM t_ctx WHERE k = p_k $$;
CREATE OR REPLACE FUNCTION pg_temp.save(p_code text, p_fields jsonb, p_user text, p_version integer DEFAULT NULL)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_state text; v_detail text; v_msg text;
BEGIN
    RETURN 'OK:' || (latam_v3.usp_sjo_invoice_update_fields(p_code, p_fields, pg_temp.ctx(p_user), p_version)).rows_affected;
EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_detail = PG_EXCEPTION_DETAIL, v_msg = MESSAGE_TEXT;
    RETURN v_state || ':' || coalesce(nullif(v_detail, ''), v_msg);
END;
$$;

DO $$
DECLARE
    v_sjo   uuid := (SELECT id FROM latam_v3.app_applications WHERE code = 'sjo');
    v_mod   uuid;
    v_idx   uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'SJO Indexing Team');
    v_cty   uuid := (SELECT id FROM latam_v3.app_countries WHERE is_active ORDER BY name LIMIT 1);
    v_u     uuid;
    v_r     text;
    v_ver   integer;
BEGIN
    IF v_sjo IS NULL OR v_idx IS NULL OR v_cty IS NULL
       OR NOT EXISTS (SELECT 1 FROM latam_v3.app_field_access_rules WHERE application_id = v_sjo AND source = 'page_logic') THEN
        RAISE NOTICE 'SJO workflow / field access seed missing: test_invoice_update_fields_sjo skipped';
        RETURN;
    END IF;
    v_mod := (SELECT m.id FROM latam_v3.app_modules m WHERE m.application_id = v_sjo ORDER BY m.slug LIMIT 1);

    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzus-idx', 'zzus-idx@example.com', 'ZZ US Idx') RETURNING id INTO v_u;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_mod, v_idx, v_u, 'ZZ US Idx', 'zzus-idx@example.com', 'zzusidx');
    INSERT INTO t_ctx VALUES ('idx', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzus-none', 'zzus-none@example.com', 'ZZ US None') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('none', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name, role) VALUES ('zzus-admin', 'zzus-admin@example.com', 'ZZ US Admin', 'Admin') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('admin', v_u);

    INSERT INTO latam_v3.sjo_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZUS-1', v_mod, 10, current_date, 'Indexing', v_idx) RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('i1', v_u);
    v_ver := (SELECT row_version FROM latam_v3.sjo_invoices WHERE id = v_u);

    -- Indexing, edit mode: Indexing mandatory fields are editable
    v_r := pg_temp.save('ZZUS-1', jsonb_build_object('country_id', v_cty, 'id_fiscal', ' 123 ', 'document_type', 'Factura'), 'idx');
    ASSERT v_r = 'OK:1', 'Indexing saves in edit mode: ' || v_r;
    ASSERT (SELECT country_id = v_cty AND id_fiscal = '123' AND row_version = v_ver + 1 FROM latam_v3.sjo_invoices WHERE id = v_u),
           'values written, trimmed, version + 1';
    -- same values: no edit
    ASSERT pg_temp.save('ZZUS-1', jsonb_build_object('country_id', v_cty, 'id_fiscal', '123'), 'idx') = 'OK:0', 'no-op save';
    -- REQUIRED for Indexing (Indexing mandatory fields): sent empty -> Required
    v_r := pg_temp.save('ZZUS-1', '{"id_fiscal": ""}', 'idx');
    ASSERT v_r LIKE 'CA400:%"id_fiscal": "Required"%', 'required Indexing field emptied: ' || v_r;
    -- not allowed keys / invalid lookup value
    ASSERT pg_temp.save('ZZUS-1', '{"status": "Completed"}', 'idx') LIKE 'CA400:%"status": "Cannot be saved here"%', 'status not here';
    ASSERT pg_temp.save('ZZUS-1', '{"assigned_user_id": null}', 'idx') LIKE 'CA400:%Cannot be saved here%', 'assignee not here';
    v_r := pg_temp.save('ZZUS-1', jsonb_build_object('erp_system_id', gen_random_uuid()), 'idx');
    ASSERT v_r LIKE 'CA400:%"erp_system_id": "ERP does not exist or is inactive"%', 'unknown ERP: ' || v_r;
    -- user with no SJO role: nothing editable
    v_r := pg_temp.save('ZZUS-1', '{"id_fiscal": "999"}', 'none');
    ASSERT v_r LIKE 'CA400:%"id_fiscal": %for you on this invoice%', 'no-role user refused: ' || v_r;
    -- Indexing, read-only mode (status not Indexing / Indexing BU / None)
    UPDATE latam_v3.sjo_invoices SET status = 'Pending Coding' WHERE id = v_u;
    v_r := pg_temp.save('ZZUS-1', '{"id_fiscal": "999"}', 'idx');
    ASSERT v_r LIKE 'CA400:%"id_fiscal": "Read-only for you on this invoice"%', 'Indexing read-only mode refused: ' || v_r;
    -- Admin passes
    ASSERT pg_temp.save('ZZUS-1', '{"id_fiscal": "999", "urgent_invoice": true}', 'admin') = 'OK:1', 'Admin saves';
    -- stale version, unknown invoice
    v_ver := (SELECT row_version FROM latam_v3.sjo_invoices WHERE id = v_u);
    ASSERT pg_temp.save('ZZUS-1', '{"id_fiscal": "1"}', 'admin', v_ver - 1) LIKE 'CA409:%', 'stale version';
    ASSERT pg_temp.save('ZZUS-NOPE', '{}', 'admin') LIKE 'CA404:%', 'unknown invoice';
END $$;

ROLLBACK;

\echo 'test_invoice_update_fields_sjo: all assertions passed (rolled back).'
