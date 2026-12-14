-- =====================================================================
-- "LATAM_V2".ufn_invoice_view_check - Reports tab / invoice list views (ported off the old app / app_auth schemas).
-- Source: the live LATAM_V2 function of 2026-12-10, with app.app_modules -> application_master,
-- app_auth.users -> application_user, app.* helpers / types -> their LATAM_V2 copies.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_invoice_view_check(p_module_id uuid, p_user_id uuid, p_name text, p_definition jsonb)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE
AS $function$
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
$function$
;
