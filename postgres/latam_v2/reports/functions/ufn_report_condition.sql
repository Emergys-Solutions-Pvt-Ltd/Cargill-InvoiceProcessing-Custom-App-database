-- =====================================================================
-- "LATAM_V2".ufn_report_condition - SQL condition of one report filter (report builder "Filters")
-- p_expr / p_type come from "LATAM_V2".ufn_report_catalog (trusted SQL); p_value is user input and enters the
-- result only as a quoted literal (format %L), checked against the field type first.
-- p_value: one value, or several separated by commas (equals / not-equals / contains / not-contains /
-- starts-with: any of them; Salesforce style). Text compares case-insensitively.
-- Operators by type:
--   text                  equals, not-equals, contains, not-contains, starts-with, is-empty, is-not-empty
--   number, date,         equals, not-equals, less-than, greater-than, less-or-equal, greater-or-equal,
--   datetime (by day)     is-empty, is-not-empty          (date values YYYY-MM-DD)
--   boolean               equals, not-equals (true/false, yes/no, si/no, 1/0), is-empty, is-not-empty
-- Errors: CA400 unknown operator for the type, missing / invalid value
-- Used by: "LATAM_V2".ufn_report_build
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_condition(p_expr text, p_type text, p_operator text, p_value text, p_label text)
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_op    text := lower(btrim(coalesce(p_operator, '')));
    v_vals  text[] := ARRAY(SELECT btrim(x) FROM unnest(string_to_array(coalesce(p_value, ''), ',')) x WHERE btrim(x) <> '');
    v_e     text := CASE WHEN p_type IN ('date', 'datetime') THEN format('((%s)::date)', p_expr) ELSE format('(%s)', p_expr) END;
    v_cast  text := CASE p_type WHEN 'number' THEN 'numeric' WHEN 'boolean' THEN 'boolean' WHEN 'text' THEN 'text' ELSE 'date' END;
    v_sym   text;
    v_bool  text;
BEGIN
    IF v_op = 'is-empty' THEN
        RETURN CASE WHEN p_type = 'text' THEN format('nullif(btrim(%s::text), '''') IS NULL', v_e) ELSE format('%s IS NULL', v_e) END;
    ELSIF v_op = 'is-not-empty' THEN
        RETURN CASE WHEN p_type = 'text' THEN format('nullif(btrim(%s::text), '''') IS NOT NULL', v_e) ELSE format('%s IS NOT NULL', v_e) END;
    END IF;

    IF cardinality(v_vals) = 0 THEN
        RAISE EXCEPTION 'Enter a value for the filter on %.', p_label USING ERRCODE = 'CA400';
    END IF;
    IF cardinality(v_vals) > 100 THEN
        RAISE EXCEPTION 'The filter on % has too many values (at most 100).', p_label USING ERRCODE = 'CA400';
    END IF;

    IF p_type = 'text' THEN
        CASE v_op
            WHEN 'equals' THEN
                RETURN format('lower(%s::text) = ANY (%L::text[])', v_e, ARRAY(SELECT lower(x) FROM unnest(v_vals) x));
            WHEN 'not-equals' THEN
                RETURN format('(%1$s IS NULL OR lower(%1$s::text) <> ALL (%2$L::text[]))', v_e, ARRAY(SELECT lower(x) FROM unnest(v_vals) x));
            WHEN 'contains' THEN
                RETURN format('%s::text ILIKE ANY (%L::text[])', v_e, ARRAY(SELECT app.ufn_like_contains(x) FROM unnest(v_vals) x));
            WHEN 'not-contains' THEN
                RETURN format('NOT coalesce(%s::text ILIKE ANY (%L::text[]), false)', v_e, ARRAY(SELECT app.ufn_like_contains(x) FROM unnest(v_vals) x));
            WHEN 'starts-with' THEN
                RETURN format('%s::text ILIKE ANY (%L::text[])', v_e, ARRAY(SELECT substr(app.ufn_like_contains(x), 2) FROM unnest(v_vals) x));
            ELSE NULL;
        END CASE;
        RAISE EXCEPTION 'Operator ''%'' is not available for the text field %.', v_op, p_label USING ERRCODE = 'CA400';
    END IF;

    IF p_type = 'boolean' THEN
        IF cardinality(v_vals) <> 1 OR lower(v_vals[1]) NOT IN ('true', 'false', 'yes', 'no', 'si', 'sí', '1', '0') THEN
            RAISE EXCEPTION 'The filter on % needs true or false.', p_label USING ERRCODE = 'CA400';
        END IF;
        v_bool := CASE WHEN lower(v_vals[1]) IN ('true', 'yes', 'si', 'sí', '1') THEN 'true' ELSE 'false' END;
        CASE v_op
            WHEN 'equals'     THEN RETURN format('%s = %L::boolean', v_e, v_bool);
            WHEN 'not-equals' THEN RETURN format('%s IS DISTINCT FROM %L::boolean', v_e, v_bool);
            ELSE RAISE EXCEPTION 'Operator ''%'' is not available for the yes / no field %.', v_op, p_label USING ERRCODE = 'CA400';
        END CASE;
    END IF;

    -- number / date / datetime: every value must cast to the type
    BEGIN
        IF v_cast = 'numeric' THEN PERFORM v_vals::numeric[]; ELSE PERFORM v_vals::date[]; END IF;
    EXCEPTION WHEN others THEN
        RAISE EXCEPTION 'The filter on % needs %.', p_label,
            CASE WHEN v_cast = 'numeric' THEN 'numbers' ELSE 'dates (YYYY-MM-DD)' END USING ERRCODE = 'CA400';
    END;

    CASE v_op
        WHEN 'equals'     THEN RETURN format('%s = ANY (%L::%s[])', v_e, v_vals, v_cast);
        WHEN 'not-equals' THEN RETURN format('(%1$s IS NULL OR %1$s <> ALL (%2$L::%3$s[]))', v_e, v_vals, v_cast);
        ELSE NULL;
    END CASE;
    v_sym := CASE v_op WHEN 'less-than' THEN '<' WHEN 'greater-than' THEN '>' WHEN 'less-or-equal' THEN '<='
                       WHEN 'greater-or-equal' THEN '>=' END;
    IF v_sym IS NULL THEN
        RAISE EXCEPTION 'Operator ''%'' is not available for the field %.', v_op, p_label USING ERRCODE = 'CA400';
    END IF;
    IF cardinality(v_vals) <> 1 THEN
        RAISE EXCEPTION 'The filter on % takes one value with ''%''.', p_label, v_op USING ERRCODE = 'CA400';
    END IF;
    RETURN format('%s %s %L::%s', v_e, v_sym, v_vals[1], v_cast);
END;
$$;
