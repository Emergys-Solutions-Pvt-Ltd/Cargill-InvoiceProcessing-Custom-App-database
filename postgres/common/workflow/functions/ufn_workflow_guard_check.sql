-- =====================================================================
-- latam_v3.ufn_workflow_guard_check - true when guard p_guard_code passes for the invoice / request payload
-- Value = p_payload ->> payload_key when the payload has that key, else p_invoice ->> column_name.
-- Unknown or inactive guard, or a value that cannot be read: false (fail closed).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_guard_check(p_guard_code text, p_invoice jsonb, p_payload jsonb)
RETURNS boolean
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    g       latam_v3.app_workflow_guards;
    v_value text;
BEGIN
    SELECT * INTO g FROM latam_v3.app_workflow_guards WHERE code = p_guard_code AND is_active;
    IF g.id IS NULL THEN
        RETURN false;
    END IF;
    IF g.payload_key IS NOT NULL AND coalesce(p_payload, '{}'::jsonb) ? g.payload_key THEN
        v_value := p_payload ->> g.payload_key;
    ELSIF g.column_name IS NOT NULL THEN
        v_value := p_invoice ->> g.column_name;
    END IF;
    v_value := nullif(btrim(v_value), '');

    RETURN CASE g.check_kind
        WHEN 'TRUE'      THEN coalesce(lower(v_value) IN ('true', 't', '1', 'yes'), false)
        WHEN 'NOT_TRUE'  THEN NOT coalesce(lower(v_value) IN ('true', 't', '1', 'yes'), false)
        WHEN 'NOT_EMPTY' THEN v_value IS NOT NULL
        WHEN 'EMPTY'     THEN v_value IS NULL
        WHEN 'EQUALS'    THEN coalesce(upper(v_value) = upper(g.expected_value), false)
        ELSE false
    END;
END;
$$;
