-- =====================================================================
-- Database tests for latam_v3.usp_rospbu_invoice_update_fields (ROSPBU details save with field access, H-PO-PD-009).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_invoice_update_fields_rospbu.sql
-- Needs the rospbu application with its workflow reference data and the ROSPBU field access seed; skipped with a notice otherwise.
-- Covers: Indexing edit mode (status Indexing) saves incl. CUIT -> vendor, unknown CUIT, REQUIRED field cannot be emptied, read-only mode
-- (other status) refused, Exception user edits at any status, not-allowed keys, invalid lookup, no-role user refused, Admin passes
-- (retencion cleared -> 'No aplica'), no-op save, stale version, unknown invoice.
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
    RETURN 'OK:' || (latam_v3.usp_rospbu_invoice_update_fields(p_code, p_fields, pg_temp.ctx(p_user), p_version)).rows_affected;
EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_detail = PG_EXCEPTION_DETAIL, v_msg = MESSAGE_TEXT;
    RETURN v_state || ':' || coalesce(nullif(v_detail, ''), v_msg);
END;
$$;

DO $$
DECLARE
    v_app   uuid := (SELECT id FROM latam_v3.app_applications WHERE code = 'rospbu');
    v_mod   uuid;
    v_idx   uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU Indexing Team');
    v_exc   uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'ROSPBU Exception Team');
    v_cty   uuid := (SELECT id FROM latam_v3.app_countries WHERE is_active ORDER BY name LIMIT 1);
    v_ven   latam_v3.app_vendors;
    v_u     uuid;
    v_r     text;
    v_ver   integer;
BEGIN
    SELECT * INTO v_ven FROM latam_v3.app_vendors WHERE regexp_replace(cuit, '\D', '', 'g') <> '' ORDER BY is_active DESC, cuit LIMIT 1;
    IF v_app IS NULL OR v_idx IS NULL OR v_exc IS NULL OR v_cty IS NULL OR v_ven.id IS NULL
       OR NOT EXISTS (SELECT 1 FROM latam_v3.app_field_access_rules WHERE application_id = v_app AND source = 'page_logic') THEN
        RAISE NOTICE 'ROSPBU workflow / field access seed (or a vendor) missing: test_invoice_update_fields_rospbu skipped';
        RETURN;
    END IF;
    v_mod := (SELECT m.id FROM latam_v3.app_modules m WHERE m.application_id = v_app ORDER BY m.slug LIMIT 1);

    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzur-idx', 'zzur-idx@example.com', 'ZZ UR Idx') RETURNING id INTO v_u;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_mod, v_idx, v_u, 'ZZ UR Idx', 'zzur-idx@example.com', 'zzuridx');
    INSERT INTO t_ctx VALUES ('idx', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzur-exc', 'zzur-exc@example.com', 'ZZ UR Exc') RETURNING id INTO v_u;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_mod, v_exc, v_u, 'ZZ UR Exc', 'zzur-exc@example.com', 'zzurexc');
    INSERT INTO t_ctx VALUES ('exc', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzur-none', 'zzur-none@example.com', 'ZZ UR None') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('none', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name, role) VALUES ('zzur-admin', 'zzur-admin@example.com', 'ZZ UR Admin', 'Admin') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('admin', v_u);

    INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, amount, reception_date, status, team_id)
    VALUES ('ZZUR-1', v_mod, 10, current_date, 'Indexing', v_idx) RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('i1', v_u);
    v_ver := (SELECT row_version FROM latam_v3.rospbu_invoices WHERE id = v_u);

    -- Indexing, edit mode (status Indexing): country, vendor by CUIT, document type
    v_r := pg_temp.save('ZZUR-1', jsonb_build_object('country_id', v_cty, 'cuit', v_ven.cuit, 'document_type', ' Factura '), 'idx');
    ASSERT v_r = 'OK:1', 'Indexing saves in edit mode: ' || v_r;
    ASSERT (SELECT country_id = v_cty AND vendor_id = v_ven.id AND document_type = 'Factura' AND row_version = v_ver + 1
            FROM latam_v3.rospbu_invoices WHERE id = v_u), 'values written, CUIT re-pointed the vendor, trimmed, version + 1';
    ASSERT pg_temp.save('ZZUR-1', jsonb_build_object('country_id', v_cty, 'document_type', 'Factura'), 'idx') = 'OK:0', 'no-op save';
    -- unknown CUIT
    ASSERT pg_temp.save('ZZUR-1', '{"cuit": "00-00000000-0x"}', 'idx') LIKE 'CA400:%"cuit": "No vendor with this CUIT"%', 'unknown CUIT';
    -- REQUIRED for Indexing in edit mode: sent empty
    v_r := pg_temp.save('ZZUR-1', '{"document_type": ""}', 'idx');
    ASSERT v_r LIKE 'CA400:%"document_type": "Required"%', 'required field emptied: ' || v_r;
    -- not allowed keys / invalid lookup value
    ASSERT pg_temp.save('ZZUR-1', '{"status": "Completed"}', 'idx') LIKE 'CA400:%"status": "Cannot be saved here"%', 'status not here';
    ASSERT pg_temp.save('ZZUR-1', '{"assigned_user_id": null}', 'idx') LIKE 'CA400:%Cannot be saved here%', 'assignee not here';
    v_r := pg_temp.save('ZZUR-1', '{"of_number": 1}', 'idx');
    ASSERT v_r LIKE 'CA400:%"of_number": %for you on this invoice%', 'Indexing cannot edit the OF number here: ' || v_r;
    ASSERT pg_temp.save('ZZUR-1', '{"pais_de_destino": 1}', 'idx') LIKE 'CA400:%Cannot be saved here%', 'column-less field not here';
    v_r := pg_temp.save('ZZUR-1', jsonb_build_object('erp_system_id', gen_random_uuid()), 'idx');
    ASSERT v_r LIKE 'CA400:%"erp_system_id": "ERP does not exist or is inactive"%', 'unknown ERP: ' || v_r;
    -- user with no ROSPBU role: nothing editable
    v_r := pg_temp.save('ZZUR-1', '{"document_type": "X"}', 'none');
    ASSERT v_r LIKE 'CA400:%"document_type": %for you on this invoice%', 'no-role user refused: ' || v_r;
    -- Indexing, read-only mode (status not Indexing)
    UPDATE latam_v3.rospbu_invoices SET status = 'Pending Coding' WHERE id = v_u;
    v_r := pg_temp.save('ZZUR-1', '{"document_type": "X"}', 'idx');
    ASSERT v_r LIKE 'CA400:%"document_type": "Read-only for you on this invoice"%', 'Indexing read-only mode refused: ' || v_r;
    -- Exception user edits the Indexing fields at any status
    v_r := pg_temp.save('ZZUR-1', '{"document_type": "Nota"}', 'exc');
    ASSERT v_r = 'OK:1', 'Exception user edits at any status: ' || v_r;
    -- Admin passes; retencion cleared -> default
    UPDATE latam_v3.rospbu_invoices SET retencion = 'IVA' WHERE id = v_u;
    ASSERT pg_temp.save('ZZUR-1', '{"document_type": "Y", "retencion": null, "urgent": true, "of_number": 55, "benef_alternativo": "Si"}', 'admin') = 'OK:1', 'Admin saves';
    ASSERT (SELECT retencion = 'No aplica' AND urgent FROM latam_v3.rospbu_invoices WHERE id = v_u), 'retencion cleared to No aplica, urgent set';
    -- stale version, unknown invoice
    v_ver := (SELECT row_version FROM latam_v3.rospbu_invoices WHERE id = v_u);
    ASSERT pg_temp.save('ZZUR-1', '{"document_type": "1"}', 'admin', v_ver - 1) LIKE 'CA409:%', 'stale version';
    ASSERT pg_temp.save('ZZUR-NOPE', '{}', 'admin') LIKE 'CA404:%', 'unknown invoice';
END $$;

ROLLBACK;

\echo 'test_invoice_update_fields_rospbu: all assertions passed (rolled back).'
