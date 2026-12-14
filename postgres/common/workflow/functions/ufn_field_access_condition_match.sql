-- =====================================================================
-- latam_v3.ufn_field_access_condition_match - does a field access condition hold for an invoice?
-- p_invoice = the invoice row as jsonb (latam_v3.ufn_workflow_invoice_get); p_process_code / p_process_name /
-- p_owner_team = the invoice's process and owning team, looked up once by the caller.
-- NULL or {} condition = true. All keys must hold (AND); "not" negates its nested condition.
-- A value counts as set when it is not null, not '' and not false. Text compares are case-insensitive.
-- Used by: latam_v3.usp_field_access_get
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_field_access_condition_match(p_condition jsonb, p_invoice jsonb,
                                                                p_process_code text, p_process_name text, p_owner_team text)
RETURNS boolean
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_key   text;
    v_val   jsonb;
    v_col   text;
BEGIN
    IF p_condition IS NULL OR jsonb_typeof(p_condition) <> 'object' THEN
        RETURN true;
    END IF;
    FOR v_key, v_val IN SELECT key, value FROM jsonb_each(p_condition) LOOP
        IF v_key = 'process' THEN
            IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(v_val) x
                           WHERE lower(x) IN (lower(p_process_code), lower(p_process_name))) THEN
                RETURN false;
            END IF;
        ELSIF v_key = 'status' THEN
            IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(v_val) x WHERE lower(x) = lower(p_invoice ->> 'status')) THEN
                RETURN false;
            END IF;
        ELSIF v_key = 'ownerTeam' THEN
            IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(v_val) x WHERE lower(x) = lower(p_owner_team)) THEN
                RETURN false;
            END IF;
        ELSIF v_key IN ('fieldSet', 'fieldEmpty') THEN
            FOR v_col IN SELECT jsonb_array_elements_text(CASE WHEN jsonb_typeof(v_val) = 'array' THEN v_val
                                                               ELSE jsonb_build_array(v_val) END) LOOP
                IF (coalesce(btrim(p_invoice ->> v_col), '') NOT IN ('', 'false')) <> (v_key = 'fieldSet') THEN
                    RETURN false;
                END IF;
            END LOOP;
        ELSIF v_key = 'fieldIn' THEN
            FOR v_col IN SELECT jsonb_object_keys(v_val) LOOP
                IF NOT EXISTS (SELECT 1 FROM jsonb_array_elements_text(v_val -> v_col) x
                               WHERE lower(btrim(x)) = lower(btrim(p_invoice ->> v_col))) THEN
                    RETURN false;
                END IF;
            END LOOP;
        ELSIF v_key = 'not' THEN
            IF latam_v3.ufn_field_access_condition_match(v_val, p_invoice, p_process_code, p_process_name, p_owner_team) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;
    RETURN true;
END;
$$;
