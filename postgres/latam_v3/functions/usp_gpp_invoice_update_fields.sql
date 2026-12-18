-- =====================================================================
-- latam_v3.usp_gpp_invoice_update_fields - GP Invoice Details "Save" as a patch, with the field access check inside
-- the database (H-BE-DB-003). Hand-written (GP only), not generated: SJO / ROSPBU keep usp_invoice_update_details.
-- Request:  p_invoice_code
--           p_fields: jsonb object, keys = column names (snake_case) from c_fields below, plus "cuit".
--                     Only keys present are touched; null or '' clears (booleans -> false, claim_number -> 0;
--                     amount / currency_code cannot be cleared). A value equal to the stored one is not an edit.
--                     "cuit" re-points vendor_id to the existing latam_v3.app_vendors row with that CUIT (digits compared;
--                     no vendor is created or edited); null clears the vendor. Access key = "cuit".
--           p_updated_by: the user saving (actor of the access check and of the audit lines)
--           p_expected_version: optional row_version; CA409 when the invoice changed meanwhile
-- Access:   app role Admin (latam_v3.app_auth_users.role, read here, not passed in): no check.
--           Others: per field the access of latam_v3.usp_field_access_get(screen invoice_details) on the stored invoice.
--           A CHANGED field must be EDITABLE or REQUIRED, else the whole save is refused.
--           REQUIRED: every field sent in p_fields that is REQUIRED for the user must be non-empty after the save
--           (null, '' or false = empty). c_required_scope = 'ALL' would check every REQUIRED field instead
--           (user decision 2026-12-14, O2 chat: sent fields only).
-- Response: latam_v3.udt_row_count_result (1 = saved, 0 = nothing changed; row_version + 1 only when something changed).
--           One Audit History line per changed column (trigger trg_gpp_invoices_audit, actor = p_updated_by).
-- Errors:   CA400 not an object / field not allowed / invalid values / not editable / required empty:
--                 MESSAGE one line naming the fields, DETAIL = '{"fieldErrors": {"<field>": "<reason>", ...}}'
--           CA404 invoice not found; CA409 stale p_expected_version
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_gpp_invoice_update_fields(
    p_invoice_code      text,
    p_fields            jsonb,
    p_updated_by        uuid,
    p_expected_version  integer DEFAULT NULL
)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    c_fields CONSTANT text[] := ARRAY[
        -- text
        'accounting_register', 'additional_info', 'adjustment_approval', 'adjustment_doc', 'branch_plant', 'center', 'code_type',
        'code_of_imputation', 'code_of_imputation_str', 'cost_center', 'drei', 'filenet_id', 'first_invoice_number',
        'first_invoice_number_cancel', 'second_invoice_number', 'second_invoice_number_cancel', 'invoice_1a_2a_cancel',
        'installment_payment', 'invoice_type', 'jde_number', 'nro_de_o6', 'observation', 'order_type', 'po_number', 'producto',
        'reject_observation', 'reject_reason', 'sub_process', 'x1_number',
        -- numeric, date, boolean, char, uuid
        'amount', 'cantidad', 'cae_number', 'exchange_rate', 'claim_number',
        'invoice_date', 'cae_expiration_date', 'due_date_invoice',
        'has_po', 'is_distribution', 'is_high_priority', 'is_invoice_paid',
        'currency_code', 'origin_city_id', 'destination_city_id', 'process_id',
        -- vendor by CUIT
        'cuit'];
    c_required_scope CONSTANT text := 'SENT';      -- 'SENT' (fields in p_fields) | 'ALL' (every REQUIRED field)
    v_id        uuid;
    v_app       latam_v3.app_applications;
    v_inv       jsonb;
    v_key       text;
    v_val       jsonb;
    v_col       text;
    v_type      text;
    v_maxlen    integer;
    v_new       text;
    v_old       text;
    v_after     jsonb := '{}'::jsonb;     -- field key -> value after the save (sent fields)
    v_set       jsonb := '{}'::jsonb;     -- column -> [new value, type] of the changed columns
    v_changed   text[] := '{}';
    v_err       jsonb := '{}'::jsonb;
    v_access    jsonb := '{}'::jsonb;
    v_acc       text;
    v_sql       text;
    v_rows      integer;
BEGIN
    SELECT i.id INTO v_id FROM latam_v3.gpp_invoices i WHERE i.invoice_code = p_invoice_code;
    IF v_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    SELECT a.* INTO v_app
    FROM latam_v3.gpp_invoices i JOIN latam_v3.app_modules m ON m.id = i.module_id JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE i.id = v_id;
    v_inv := latam_v3.ufn_workflow_invoice_get(v_app, v_id, true);        -- locks the row

    IF p_fields IS NULL OR jsonb_typeof(p_fields) <> 'object' THEN
        RAISE EXCEPTION 'Fields must be a JSON object.' USING ERRCODE = 'CA400';
    END IF;
    IF p_expected_version IS NOT NULL AND (v_inv ->> 'row_version')::integer <> p_expected_version THEN
        RAISE EXCEPTION 'This invoice was changed by someone else. Reload it and try again.' USING ERRCODE = 'CA409';
    END IF;

    -- 1. Only whitelisted keys
    SELECT jsonb_object_agg(k, 'Cannot be saved here'::text) INTO v_err FROM jsonb_object_keys(p_fields) k WHERE k <> ALL (c_fields);
    IF v_err IS NOT NULL THEN
        RAISE EXCEPTION '%', (SELECT 'Field ' || string_agg(k, ', ' ORDER BY k) || ' cannot be saved here.' FROM jsonb_object_keys(v_err) k)
              USING ERRCODE = 'CA400', DETAIL = jsonb_build_object('fieldErrors', v_err)::text;
    END IF;
    v_err := '{}'::jsonb;

    -- 2. Normalise and validate each value; find the changed ones
    FOR v_key, v_val IN SELECT key, value FROM jsonb_each(p_fields) LOOP
        v_new := CASE WHEN jsonb_typeof(v_val) = 'null' THEN NULL ELSE nullif(btrim(v_val #>> '{}'), '') END;

        IF v_key = 'cuit' THEN
            v_col := 'vendor_id';
            v_type := 'uuid';
            IF v_new IS NOT NULL THEN
                SELECT v.id::text INTO v_new FROM latam_v3.app_vendors v
                WHERE regexp_replace(v.cuit, '\D', '', 'g') = regexp_replace(v_new, '\D', '', 'g')
                  AND regexp_replace(v_new, '\D', '', 'g') <> ''
                ORDER BY v.is_active DESC, v.cuit LIMIT 1;
                IF v_new IS NULL THEN
                    v_err := v_err || jsonb_build_object(v_key, 'No vendor with this CUIT');
                    CONTINUE;
                END IF;
            END IF;
            v_old := v_inv ->> 'vendor_id';
        ELSE
            v_col := v_key;
            SELECT format_type(a.atttypid, a.atttypmod),
                   CASE WHEN a.atttypid IN ('varchar'::regtype, 'bpchar'::regtype) AND a.atttypmod > 4 THEN a.atttypmod - 4 END
              INTO v_type, v_maxlen
            FROM pg_attribute a WHERE a.attrelid = 'latam_v3.gpp_invoices'::regclass AND a.attname = v_col AND NOT a.attisdropped;

            IF v_new IS NULL THEN
                IF v_type = 'boolean' THEN
                    v_new := 'false';
                ELSIF v_col = 'claim_number' THEN
                    v_new := '0';
                ELSIF v_col IN ('amount', 'currency_code') THEN
                    v_err := v_err || jsonb_build_object(v_key, 'Cannot be empty');
                    CONTINUE;
                END IF;
            END IF;
            IF v_new IS NOT NULL THEN
                IF v_col = 'currency_code' THEN
                    v_new := upper(v_new);
                END IF;
                IF v_maxlen IS NOT NULL AND char_length(v_new) > v_maxlen THEN
                    v_err := v_err || jsonb_build_object(v_key, format('Too long (max %s characters)', v_maxlen));
                    CONTINUE;
                END IF;
                BEGIN
                    EXECUTE format('SELECT (%L::%s)::text', v_new, v_type) INTO v_new;
                EXCEPTION WHEN OTHERS THEN
                    v_err := v_err || jsonb_build_object(v_key, 'Invalid value');
                    CONTINUE;
                END;
                IF v_col IN ('amount', 'claim_number') AND v_new::numeric < 0 THEN
                    v_err := v_err || jsonb_build_object(v_key, 'Cannot be negative');
                    CONTINUE;
                ELSIF v_col = 'process_id' AND NOT EXISTS (SELECT 1 FROM latam_v3.app_processes WHERE id = v_new::uuid AND is_active) THEN
                    v_err := v_err || jsonb_build_object(v_key, 'Process does not exist or is inactive');
                    CONTINUE;
                ELSIF v_col IN ('origin_city_id', 'destination_city_id') AND NOT EXISTS (SELECT 1 FROM latam_v3.app_cities WHERE id = v_new::uuid) THEN
                    v_err := v_err || jsonb_build_object(v_key, 'City does not exist');
                    CONTINUE;
                END IF;
            END IF;
            v_old := v_inv ->> v_col;
            IF v_old IS NOT NULL THEN
                EXECUTE format('SELECT (%L::%s)::text', v_old, v_type) INTO v_old;
            END IF;
        END IF;

        v_after := v_after || jsonb_build_object(v_key, v_new);
        IF v_new IS DISTINCT FROM v_old THEN
            v_changed := v_changed || v_key;
            v_set := v_set || jsonb_build_object(v_col, jsonb_build_array(v_new, v_type));
        END IF;
    END LOOP;

    -- 3. Field access (not for Admin)
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE id = p_updated_by AND role = 'Admin' AND status = 'Active') THEN
        SELECT coalesce(jsonb_object_agg(lower(f.field_key), f.access), '{}'::jsonb) INTO v_access
        FROM latam_v3.usp_field_access_get(v_app.code, v_id, p_updated_by, 'invoice_details') f;

        FOREACH v_key IN ARRAY v_changed LOOP
            v_acc := coalesce(v_access ->> v_key, 'READ_ONLY');
            IF v_acc NOT IN ('EDITABLE', 'REQUIRED') AND NOT v_err ? v_key THEN
                v_err := v_err || jsonb_build_object(v_key, CASE WHEN v_acc = 'HIDDEN' THEN 'Not available for you on this invoice'
                                                                 ELSE 'Read-only for you on this invoice' END);
            END IF;
        END LOOP;

        FOR v_key IN SELECT key FROM jsonb_each_text(v_access) WHERE value = 'REQUIRED' LOOP
            CONTINUE WHEN v_key <> ALL (c_fields) OR v_err ? v_key;
            CONTINUE WHEN c_required_scope = 'SENT' AND NOT p_fields ? v_key;
            v_new := CASE WHEN v_after ? v_key THEN v_after ->> v_key
                          ELSE v_inv ->> (CASE WHEN v_key = 'cuit' THEN 'vendor_id' ELSE v_key END) END;
            IF coalesce(btrim(v_new), '') IN ('', 'false') THEN
                v_err := v_err || jsonb_build_object(v_key, 'Required');
            END IF;
        END LOOP;
    END IF;

    IF v_err <> '{}'::jsonb THEN
        RAISE EXCEPTION '%', (SELECT 'Cannot save: ' || string_agg(key || ' (' || value || ')', ', ' ORDER BY key) || '.'
                              FROM jsonb_each_text(v_err))
              USING ERRCODE = 'CA400', DETAIL = jsonb_build_object('fieldErrors', v_err)::text;
    END IF;

    IF cardinality(v_changed) = 0 THEN
        RETURN ROW(0)::latam_v3.udt_row_count_result;
    END IF;

    -- 4. Write the changed columns (types from the catalog, values as literals)
    PERFORM set_config('app.user_id', coalesce(p_updated_by::text, ''), true);
    SELECT string_agg(format('%I = %s', key, CASE WHEN value ->> 0 IS NULL THEN 'NULL'
                                                  ELSE format('%L::%s', value ->> 0, value ->> 1) END), ', ')
      INTO v_sql FROM jsonb_each(v_set);
    EXECUTE format('UPDATE latam_v3.gpp_invoices SET %s, row_version = row_version + 1, updated_by = coalesce($2, updated_by), '
                   'updated_at = now() WHERE id = $1', v_sql)
      USING v_id, p_updated_by;
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RETURN ROW(v_rows)::latam_v3.udt_row_count_result;
END;
$$;
