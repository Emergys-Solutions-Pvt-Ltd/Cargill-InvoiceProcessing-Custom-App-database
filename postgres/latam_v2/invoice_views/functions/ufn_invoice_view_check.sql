-- =====================================================================
-- "LATAM_V2".ufn_invoice_view_check - checks the name and definition of a view and returns the definition to store:
-- invoice_code first among the columns (the list links each row by it), no "search" (typed on the page).
-- Errors:   CA400 blank / too long name, grouping, invalid definition ("LATAM_V2".ufn_report_build), CA404 unknown module
-- Used by: usp_invoice_view_create, usp_invoice_view_update
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_view_check(p_module_id uuid, p_user_id uuid, p_name text, p_definition jsonb)
RETURNS jsonb
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_name  text := btrim(coalesce(p_name, ''));
    v_def   jsonb := coalesce(p_definition, '{}'::jsonb);
BEGIN
    IF v_name = '' THEN
        RAISE EXCEPTION 'View name is required.' USING ERRCODE = 'CA400';
    END IF;
    IF length(v_name) > 100 THEN
        RAISE EXCEPTION 'View name is limited to 100 characters.' USING ERRCODE = 'CA400';
    END IF;
    IF jsonb_typeof(v_def) <> 'object' THEN
        RAISE EXCEPTION 'The view definition must be an object.' USING ERRCODE = 'CA400';
    END IF;
    IF nullif(btrim(v_def->>'groupBy'), '') IS NOT NULL THEN
        RAISE EXCEPTION 'An invoice view cannot be grouped.' USING ERRCODE = 'CA400';
    END IF;
    v_def := v_def - 'search' - 'groupBy';
    IF jsonb_typeof(v_def->'columns') = 'array' THEN
        v_def := jsonb_set(v_def, '{columns}',
            '["invoice_code"]'::jsonb || coalesce((SELECT jsonb_agg(c ORDER BY n) FROM jsonb_array_elements(v_def->'columns') WITH ORDINALITY AS t(c, n)
                                                   WHERE c <> '"invoice_code"'::jsonb), '[]'::jsonb));
    END IF;
    PERFORM "LATAM_V2".ufn_report_build(p_module_id, p_user_id, 'INVOICES', v_def);
    RETURN v_def;
END;
$$;
