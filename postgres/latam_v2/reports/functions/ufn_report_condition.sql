-- =====================================================================
-- latam_v3.ufn_report_condition - SQL condition of one report filter (report builder "Filters")
-- p_expr / p_type come from latam_v3.ufn_report_catalog (trusted SQL); p_values is user input and enters the
-- result only as a quoted literal (format %L), checked against the field type first.
-- p_values: the value list of the filter (any of them matches: equals / not-equals / contains / not-contains /
--           starts-with; text compares case-insensitively). ufn_report_build builds it from a JSON list or from
--           one comma separated string (Salesforce style).
-- Operators by type:
--   text                  equals, not-equals, contains, not-contains, starts-with, is-empty, is-not-empty
--   number, date,         equals, not-equals, less-than, greater-than, less-or-equal, greater-or-equal,
--   datetime (by day)     is-empty, is-not-empty
--   boolean               equals, not-equals (true/false, yes/no, si/no, 1/0), is-empty, is-not-empty
-- Date values: YYYY-MM-DD (always read as year-month-day, whatever the server DateStyle) or a relative value:
--   TODAY, YESTERDAY, TOMORROW, THIS_WEEK / LAST_WEEK / NEXT_WEEK (also MONTH, QUARTER, YEAR, FISCAL_QUARTER, FISCAL_YEAR), LAST_N_DAYS:n, NEXT_N_DAYS:n,
--   N_DAYS_AGO:n, LAST_N_WEEKS:n / NEXT_N_WEEKS:n (also MONTHS, QUARTERS, YEARS), CURRENT_AND_PREVIOUS_MONTH ...
--   (see latam_v3.ufn_report_range). A relative value is a period: equals = inside it, less-than = before it,
--   greater-than = after it, less-or-equal = up to its last day, greater-or-equal = from its first day.
-- p_week_start: first day of the week for the week values (ufn_report_user_week_start); NULL = the default setting
-- Errors: CA400 unknown operator for the type, missing / invalid value
-- Used by: latam_v3.ufn_report_build
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_condition(p_expr text, p_type text, p_operator text, p_values text[], p_label text, p_week_start integer DEFAULT NULL)
RETURNS text
LANGUAGE plpgsql
STABLE
SET datestyle = 'ISO, YMD'
AS $$
DECLARE
    v_op    text := lower(btrim(coalesce(p_operator, '')));
    v_vals  text[] := ARRAY(SELECT btrim(x) FROM unnest(coalesce(p_values, '{}'::text[])) x WHERE btrim(coalesce(x, '')) <> '');
    v_e     text := CASE WHEN p_type IN ('date', 'datetime') THEN format('((%s)::date)', p_expr) ELSE format('(%s)', p_expr) END;
    v_cast  text := CASE p_type WHEN 'number' THEN 'numeric' WHEN 'boolean' THEN 'boolean' WHEN 'text' THEN 'text' ELSE 'date' END;
    v_sym   text;
    v_bool  text;
    v_froms date[] := '{}';
    v_tos   date[] := '{}';
    v_val   text;
    v_tok   text[];
    v_r     record;
    v_ors   text[] := '{}';
    i       integer;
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
                RETURN format('%s::text ILIKE ANY (%L::text[])', v_e, ARRAY(SELECT latam_v3.ufn_like_contains(x) FROM unnest(v_vals) x));
            WHEN 'not-contains' THEN
                RETURN format('NOT coalesce(%s::text ILIKE ANY (%L::text[]), false)', v_e, ARRAY(SELECT latam_v3.ufn_like_contains(x) FROM unnest(v_vals) x));
            WHEN 'starts-with' THEN
                RETURN format('%s::text ILIKE ANY (%L::text[])', v_e, ARRAY(SELECT substr(latam_v3.ufn_like_contains(x), 2) FROM unnest(v_vals) x));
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

    IF p_type = 'number' THEN
        BEGIN
            PERFORM v_vals::numeric[];
        EXCEPTION WHEN others THEN
            RAISE EXCEPTION 'The filter on % needs numbers.', p_label USING ERRCODE = 'CA400';
        END;
        CASE v_op
            WHEN 'equals'     THEN RETURN format('%s = ANY (%L::numeric[])', v_e, v_vals);
            WHEN 'not-equals' THEN RETURN format('(%1$s IS NULL OR %1$s <> ALL (%2$L::numeric[]))', v_e, v_vals);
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
        RETURN format('%s %s %L::numeric', v_e, v_sym, v_vals[1]);
    END IF;

    -- date / datetime (compared by day): every value is YYYY-MM-DD or a relative value (a period from .. to)
    FOREACH v_val IN ARRAY v_vals LOOP
        IF v_val ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' THEN
            BEGIN
                v_froms := v_froms || to_date(v_val, 'YYYY-MM-DD');
                v_tos := v_tos || to_date(v_val, 'YYYY-MM-DD');
                IF to_char(v_froms[cardinality(v_froms)], 'YYYY-MM-DD') <> v_val THEN RAISE EXCEPTION 'bad'; END IF;
            EXCEPTION WHEN others THEN
                RAISE EXCEPTION 'The filter on % needs dates (YYYY-MM-DD) or relative dates such as LAST_N_DAYS:30.', p_label USING ERRCODE = 'CA400';
            END;
        ELSIF v_val ~* '^[A-Z_]+(:[0-9]{1,4})?$' THEN
            v_tok := regexp_match(v_val, '^([A-Za-z_]+)(?::([0-9]{1,4}))?$');
            v_tok[1] := replace(lower(v_tok[1]), '_', '-');
            v_tok[1] := regexp_replace(v_tok[1], '^(last|next)-n-(day|week|month|quarter|year|fiscal-quarter|fiscal-year)$', '\1-n-\2s');
            v_tok[1] := regexp_replace(v_tok[1], '^n-(day|days)-ago$', 'n-days-ago');
            BEGIN
                SELECT * INTO v_r FROM latam_v3.ufn_report_range(v_tok[1], v_tok[2]::integer, current_date, p_week_start);
            EXCEPTION WHEN SQLSTATE 'CA400' THEN
                RAISE EXCEPTION 'The filter on % has an unknown relative date ''%''.', p_label, v_val USING ERRCODE = 'CA400';
            END;
            IF v_r.d_from IS NULL THEN
                RAISE EXCEPTION 'The filter on % has an unknown relative date ''%''.', p_label, v_val USING ERRCODE = 'CA400';
            END IF;
            v_froms := v_froms || v_r.d_from;
            v_tos := v_tos || v_r.d_to;
        ELSE
            RAISE EXCEPTION 'The filter on % needs dates (YYYY-MM-DD) or relative dates such as LAST_N_DAYS:30.', p_label USING ERRCODE = 'CA400';
        END IF;
    END LOOP;

    CASE v_op
        WHEN 'equals', 'not-equals' THEN
            FOR i IN 1 .. cardinality(v_froms) LOOP
                v_ors := v_ors || CASE WHEN v_froms[i] = v_tos[i] THEN format('%s = %L::date', v_e, v_froms[i])
                                       ELSE format('%s BETWEEN %L::date AND %L::date', v_e, v_froms[i], v_tos[i]) END;
            END LOOP;
            IF v_op = 'equals' THEN RETURN '(' || array_to_string(v_ors, ' OR ') || ')'; END IF;
            RETURN format('(%s IS NULL OR NOT (%s))', v_e, array_to_string(v_ors, ' OR '));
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
    RETURN format('%s %s %L::date', v_e, v_sym,
                  CASE v_op WHEN 'less-than' THEN v_froms[1] WHEN 'greater-or-equal' THEN v_froms[1] ELSE v_tos[1] END);
END;
$$;
