-- =====================================================================
-- Database tests for latam_v3.usp_gpp_invoice_update_fields (GP details save with field access, H-BE-DB-003).
-- Runs inside one transaction and ROLLS BACK: safe on a shared database.
--   psql "<connection>" -v ON_ERROR_STOP=1 -f postgres/tests/test_invoice_update_fields.sql
-- Needs the GP application with its workflow reference data and the GP field access seed (deploy after seed/seed.sql);
-- skipped with a notice otherwise. Covers: patch + version + audit, no-op save, not-allowed key, invalid / negative /
-- empty values, read-only field refused (nothing written), Admin passes, REQUIRED on sent fields only, CUIT -> vendor,
-- stale version (CA409), user without team.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

CREATE TEMP TABLE t_ctx (k text PRIMARY KEY, v uuid) ON COMMIT DROP;
CREATE OR REPLACE FUNCTION pg_temp.ctx(p_k text) RETURNS uuid LANGUAGE sql AS $$ SELECT v FROM t_ctx WHERE k = p_k $$;
-- Runs a save; returns 'OK:<rows>' or '<sqlstate>:<detail or message>'
CREATE OR REPLACE FUNCTION pg_temp.save(p_code text, p_fields jsonb, p_user text, p_version integer DEFAULT NULL)
RETURNS text LANGUAGE plpgsql AS $$
DECLARE v_state text; v_detail text; v_msg text;
BEGIN
    RETURN 'OK:' || (latam_v3.usp_gpp_invoice_update_fields(p_code, p_fields, pg_temp.ctx(p_user), p_version)).rows_affected;
EXCEPTION WHEN OTHERS THEN
    GET STACKED DIAGNOSTICS v_state = RETURNED_SQLSTATE, v_detail = PG_EXCEPTION_DETAIL, v_msg = MESSAGE_TEXT;
    RETURN v_state || ':' || coalesce(nullif(v_detail, ''), v_msg);
END;
$$;

DO $$
DECLARE
    v_gp    uuid := (SELECT id FROM latam_v3.app_applications WHERE code = 'GP');
    v_mod   uuid;
    v_rec   uuid := (SELECT id FROM latam_v3.app_teams WHERE name = 'GP Reception Team');
    v_soe   uuid := (SELECT id FROM latam_v3.app_processes WHERE code = 'SOE');
    v_glu   uuid := (SELECT id FROM latam_v3.app_processes WHERE code = 'GLUCOVIL');
    v_u     uuid;
    v_r     text;
    v_ver   integer;
    v_n     integer;
BEGIN
    IF v_gp IS NULL OR v_rec IS NULL OR v_soe IS NULL
       OR NOT EXISTS (SELECT 1 FROM latam_v3.app_field_access_rules WHERE application_id = v_gp AND source = 'page_logic') THEN
        RAISE NOTICE 'GP workflow / field access seed missing: test_invoice_update_fields skipped';
        RETURN;
    END IF;
    v_mod := (SELECT m.id FROM latam_v3.app_modules m WHERE m.application_id = v_gp ORDER BY m.slug LIMIT 1);

    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzuf-rec', 'zzuf-rec@example.com', 'ZZ UF Rec') RETURNING id INTO v_u;
    INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias) VALUES (v_mod, v_rec, v_u, 'ZZ UF Rec', 'zzuf-rec@example.com', 'zzufrec');
    INSERT INTO t_ctx VALUES ('rec', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name) VALUES ('zzuf-none', 'zzuf-none@example.com', 'ZZ UF None') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('none', v_u);
    INSERT INTO latam_v3.app_auth_users (username, email, name, role) VALUES ('zzuf-admin', 'zzuf-admin@example.com', 'ZZ UF Admin', 'Admin') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('admin', v_u);
    INSERT INTO latam_v3.app_vendors (legal_name, cuit) VALUES ('ZZ UF Vendor', '30-99999901-7') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('vendor', v_u);

    -- SOE invoice owned by Reception
    INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id, currency_code)
    VALUES ('ZZUF-1', v_mod, 100, current_date, 'Received', v_rec, v_soe, 'USD') RETURNING id INTO v_u;
    INSERT INTO t_ctx VALUES ('i1', v_u);
    v_ver := (SELECT row_version FROM latam_v3.gpp_invoices WHERE id = v_u);

    -- patch: Reception edits due date + observation (SOE page, GP-R0216)
    v_r := pg_temp.save('ZZUF-1', '{"due_date_invoice": "2026-12-31", "observation": "  checked  "}', 'rec');
    ASSERT v_r = 'OK:1', 'Reception saves editable fields: ' || v_r;
    ASSERT (SELECT row_version FROM latam_v3.gpp_invoices WHERE id = v_u) = v_ver + 1, 'row_version + 1';
    ASSERT (SELECT due_date_invoice = '2026-12-31' AND observation = 'checked' AND amount = 100 FROM latam_v3.gpp_invoices WHERE id = v_u),
           'only the sent fields change (trimmed)';
    ASSERT (SELECT (SELECT array_agg(c ->> 'field' ORDER BY c ->> 'field') FROM jsonb_array_elements(changes) c)
                   = ARRAY['due_date_invoice', 'observation'] AND actor_user_id = pg_temp.ctx('rec')
            FROM latam_v3.app_invoice_audit_log WHERE invoice_id = v_u AND action = 'Updated' ORDER BY event_seq DESC LIMIT 1),
           'audit line with the changed columns and the actor';

    -- same values again: no edit, no version change, read-only field with unchanged value is not an edit
    v_r := pg_temp.save('ZZUF-1', jsonb_build_object('due_date_invoice', '2026-12-31', 'observation', 'checked', 'jde_number', NULL), 'rec');
    ASSERT v_r = 'OK:0', 'no-op save: ' || v_r;
    ASSERT (SELECT row_version FROM latam_v3.gpp_invoices WHERE id = v_u) = v_ver + 1, 'no-op keeps row_version';

    -- not allowed keys
    v_r := pg_temp.save('ZZUF-1', '{"status": "Rejected", "amount": 5}', 'rec');
    ASSERT v_r LIKE 'CA400:%"status": "Cannot be saved here"%', 'status cannot be saved here: ' || v_r;

    -- invalid / negative / empty
    v_r := pg_temp.save('ZZUF-1', '{"invoice_date": "not a date", "amount": -1, "currency_code": ""}', 'rec');
    ASSERT v_r LIKE 'CA400:%' AND v_r LIKE '%"amount": "Cannot be negative"%' AND v_r LIKE '%"invoice_date": "Invalid value"%'
           AND v_r LIKE '%"currency_code": "Cannot be empty"%', 'value errors as fieldErrors: ' || v_r;

    -- not in Reception's SOE block = HIDDEN by default (H-OR-DB-006): refused like read-only; nothing written
    v_r := pg_temp.save('ZZUF-1', '{"jde_number": "J-1", "observation": "again"}', 'rec');
    ASSERT v_r LIKE 'CA400:%"jde_number": "Not available for you on this invoice"%', 'hidden field refused: ' || v_r;
    ASSERT (SELECT observation = 'checked' AND jde_number IS NULL FROM latam_v3.gpp_invoices WHERE id = v_u), 'refused save writes nothing';

    -- user without team: nothing editable (observation is not in the SOE "No user" block: HIDDEN)
    v_r := pg_temp.save('ZZUF-1', '{"observation": "x"}', 'none');
    ASSERT v_r LIKE 'CA400:%"observation": "Not available for you on this invoice"%', 'no-team user refused: ' || v_r;

    -- Admin passes
    v_r := pg_temp.save('ZZUF-1', '{"jde_number": "J-1", "is_high_priority": true}', 'admin');
    ASSERT v_r = 'OK:1' AND (SELECT jde_number = 'J-1' AND is_high_priority FROM latam_v3.gpp_invoices WHERE id = v_u), 'Admin saves any whitelisted field: ' || v_r;

    -- CUIT re-points the vendor (digits compared); unknown CUIT refused
    v_r := pg_temp.save('ZZUF-1', '{"cuit": "30999999017"}', 'rec');
    ASSERT v_r = 'OK:1' AND (SELECT vendor_id FROM latam_v3.gpp_invoices WHERE id = v_u) = pg_temp.ctx('vendor'), 'CUIT -> vendor: ' || v_r;
    v_r := pg_temp.save('ZZUF-1', '{"cuit": "11-11111111-1"}', 'rec');
    ASSERT v_r LIKE 'CA400:%"cuit": "No vendor with this CUIT"%', 'unknown CUIT: ' || v_r;
    ASSERT (SELECT count(*) FROM latam_v3.app_vendors WHERE cuit = '11-11111111-1') = 0, 'no vendor created';

    -- stale version
    v_ver := (SELECT row_version FROM latam_v3.gpp_invoices WHERE id = v_u);
    v_r := pg_temp.save('ZZUF-1', '{"observation": "v"}', 'rec', v_ver - 1);
    ASSERT v_r LIKE 'CA409:%', 'stale version: ' || v_r;
    ASSERT pg_temp.save('ZZUF-1', '{"observation": "v"}', 'rec', v_ver) = 'OK:1', 'current version accepted';

    -- REQUIRED (Glucovil, Reception, GP-R0136): sent field must be filled; untouched empty REQUIRED fields do not block
    INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, amount, reception_date, status, team_id, process_id)
    VALUES ('ZZUF-2', v_mod, 1, current_date, 'Received', v_rec, v_glu) RETURNING id INTO v_u;
    ASSERT (SELECT cae_number FROM latam_v3.gpp_invoices WHERE id = v_u) IS NULL, 'fixture: CAE empty';
    v_r := pg_temp.save('ZZUF-2', '{"amount": 2}', 'rec');
    ASSERT v_r = 'OK:1', 'untouched empty REQUIRED field does not block: ' || v_r;
    v_r := pg_temp.save('ZZUF-2', '{"invoice_type": ""}', 'rec');
    ASSERT v_r LIKE 'CA400:%"invoice_type": "Required"%', 'sent REQUIRED field emptied: ' || v_r;
    v_r := pg_temp.save('ZZUF-2', '{"cae_number": "123456789012345", "invoice_type": "A"}', 'rec');
    ASSERT v_r = 'OK:1', 'REQUIRED fields filled: ' || v_r;

    -- not found
    ASSERT pg_temp.save('ZZUF-NOPE', '{}', 'rec') LIKE 'CA404:%', 'unknown invoice';
END $$;

ROLLBACK;

\echo 'test_invoice_update_fields: all assertions passed (rolled back).'
