-- =====================================================================
-- latam_v3.ufn_field_access_condition_check - validates a field access condition (shape: see
-- tables/57_field_access_rules.sql) for an application. Returns NULL when valid, else a user-facing
-- message naming the first problem: unknown key, wrong value type, unknown process / status / team,
-- or a column that the application's invoice table does not have.
-- Used by: latam_v3.usp_field_access_rule_save, reference/field_access_reference_*.sql
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_field_access_condition_check(p_application_id uuid, p_condition jsonb)
RETURNS text
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_schema  text := (SELECT db_schema FROM latam_v3.app_applications WHERE id = p_application_id);
    v_key     text;
    v_val     jsonb;
    v_item    text;
    v_col     text;
    v_msg     text;
BEGIN
    IF p_condition IS NULL THEN
        RETURN NULL;
    END IF;
    IF jsonb_typeof(p_condition) <> 'object' THEN
        RETURN 'Condition must be a JSON object.';
    END IF;

    FOR v_key, v_val IN SELECT key, value FROM jsonb_each(p_condition) LOOP
        CASE v_key
        WHEN 'process', 'status', 'ownerTeam' THEN
            IF jsonb_typeof(v_val) <> 'array' OR jsonb_array_length(v_val) = 0
               OR EXISTS (SELECT 1 FROM jsonb_array_elements(v_val) e WHERE jsonb_typeof(e) <> 'string') THEN
                RETURN format('Condition "%s" must be a non-empty list of texts.', v_key);
            END IF;
            FOR v_item IN SELECT jsonb_array_elements_text(v_val) LOOP
                IF v_key = 'process' AND NOT EXISTS (
                       SELECT 1 FROM latam_v3.app_processes p WHERE lower(p.code) = lower(v_item) OR lower(p.name) = lower(v_item)) THEN
                    RETURN format('Condition "process": unknown process %s.', v_item);
                ELSIF v_key = 'status' AND NOT EXISTS (
                       SELECT 1 FROM latam_v3.app_workflow_states s WHERE s.application_id = p_application_id AND s.kind = 'STATUS'
                                                         AND lower(s.status_code) = lower(v_item)) THEN
                    RETURN format('Condition "status": unknown status %s.', v_item);
                ELSIF v_key = 'ownerTeam' AND NOT EXISTS (SELECT 1 FROM latam_v3.app_teams t WHERE lower(t.name) = lower(v_item)) THEN
                    RETURN format('Condition "ownerTeam": unknown team %s.', v_item);
                END IF;
            END LOOP;
        WHEN 'fieldSet', 'fieldEmpty' THEN
            IF jsonb_typeof(v_val) = 'string' THEN
                v_val := jsonb_build_array(v_val);
            END IF;
            IF jsonb_typeof(v_val) <> 'array' OR jsonb_array_length(v_val) = 0
               OR EXISTS (SELECT 1 FROM jsonb_array_elements(v_val) e WHERE jsonb_typeof(e) <> 'string') THEN
                RETURN format('Condition "%s" must be a column name or a list of column names.', v_key);
            END IF;
            FOR v_col IN SELECT jsonb_array_elements_text(v_val) LOOP
                IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                               WHERE table_schema = 'latam_v3' AND table_name = v_schema || '_invoices' AND column_name = v_col) THEN
                    RETURN format('Condition "%s": unknown invoice column %s.', v_key, v_col);
                END IF;
            END LOOP;
        WHEN 'fieldIn' THEN
            IF jsonb_typeof(v_val) <> 'object' OR v_val = '{}'::jsonb THEN
                RETURN 'Condition "fieldIn" must be an object of column: [values].';
            END IF;
            FOR v_col IN SELECT jsonb_object_keys(v_val) LOOP
                IF NOT EXISTS (SELECT 1 FROM information_schema.columns
                               WHERE table_schema = 'latam_v3' AND table_name = v_schema || '_invoices' AND column_name = v_col) THEN
                    RETURN format('Condition "fieldIn": unknown invoice column %s.', v_col);
                END IF;
                IF jsonb_typeof(v_val -> v_col) <> 'array' OR jsonb_array_length(v_val -> v_col) = 0 THEN
                    RETURN format('Condition "fieldIn": %s needs a non-empty list of values.', v_col);
                END IF;
            END LOOP;
        WHEN 'not' THEN
            v_msg := latam_v3.ufn_field_access_condition_check(p_application_id, v_val);
            IF v_msg IS NOT NULL THEN
                RETURN v_msg;
            END IF;
            IF v_val IS NULL OR jsonb_typeof(v_val) <> 'object' OR v_val = '{}'::jsonb THEN
                RETURN 'Condition "not" must be a non-empty condition object.';
            END IF;
        ELSE
            RETURN format('Unknown condition key %s (allowed: process, status, ownerTeam, fieldSet, fieldEmpty, fieldIn, not).', v_key);
        END CASE;
    END LOOP;
    RETURN NULL;
END;
$$;
