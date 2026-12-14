-- =====================================================================
-- "LATAM_V2".ufn_report_logic - combines the SQL conditions of a report's filters with a Salesforce style filter logic
-- Request:  p_logic   e.g. '1 AND (2 OR 3)'; words AND, OR, NOT (any case), numbers = the 1-based position of a filter,
--                     parentheses. NULL / blank = all filters must match (AND).
--           p_conds   the conditions of filters 1..n (SQL from ufn_report_condition)
-- Response: one SQL condition. The logic text is only tokenized: every number must name an existing filter,
--           no filter may be left out, nothing else is allowed, so no text of it reaches the SQL.
-- Errors:   CA400 invalid logic (unknown character, bad number, unbalanced parentheses, missing operand / operator,
--           a filter not used)
-- Used by: "LATAM_V2".ufn_report_build
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_logic(p_logic text, p_conds text[])
RETURNS text
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_n      integer := coalesce(cardinality(p_conds), 0);
    v_logic  text := btrim(coalesce(p_logic, ''));
    v_len    integer := length(v_logic);
    v_pos    integer := 1;
    v_out    text := '';
    v_depth  integer := 0;
    v_expect_operand boolean := true;       -- an operand ( number, '(', NOT ) comes next
    v_used   boolean[] := array_fill(false, ARRAY[greatest(v_n, 1)]);
    v_ch     text;
    v_tok    text;
    v_num    integer;
    i        integer;
BEGIN
    IF v_n = 0 THEN
        RETURN NULL;
    END IF;
    IF v_logic = '' THEN
        RETURN '(' || array_to_string(p_conds, ') AND (') || ')';
    END IF;
    IF v_len > 200 THEN
        RAISE EXCEPTION 'The filter logic is too long.' USING ERRCODE = 'CA400';
    END IF;

    WHILE v_pos <= v_len LOOP
        v_ch := substr(v_logic, v_pos, 1);
        IF v_ch ~ '\s' THEN
            v_pos := v_pos + 1;
        ELSIF v_ch = '(' THEN
            IF NOT v_expect_operand THEN RAISE EXCEPTION 'Filter logic: AND or OR is missing before ''(''.' USING ERRCODE = 'CA400'; END IF;
            v_depth := v_depth + 1; v_out := v_out || '('; v_pos := v_pos + 1;
        ELSIF v_ch = ')' THEN
            IF v_expect_operand OR v_depth = 0 THEN RAISE EXCEPTION 'Filter logic: unexpected '')''.' USING ERRCODE = 'CA400'; END IF;
            v_depth := v_depth - 1; v_out := v_out || ')'; v_pos := v_pos + 1;
        ELSIF v_ch ~ '[0-9]' THEN
            v_tok := (regexp_match(substr(v_logic, v_pos), '^[0-9]+'))[1];
            v_pos := v_pos + length(v_tok);
            IF NOT v_expect_operand THEN RAISE EXCEPTION 'Filter logic: AND or OR is missing before %.', v_tok USING ERRCODE = 'CA400'; END IF;
            IF length(v_tok) > 3 THEN RAISE EXCEPTION 'Filter logic: there is no filter %.', v_tok USING ERRCODE = 'CA400'; END IF;
            v_num := v_tok::integer;
            IF v_num < 1 OR v_num > v_n THEN RAISE EXCEPTION 'Filter logic: there is no filter %.', v_tok USING ERRCODE = 'CA400'; END IF;
            v_used[v_num] := true;
            v_out := v_out || '(' || p_conds[v_num] || ')';
            v_expect_operand := false;
        ELSIF v_ch ~ '[A-Za-z]' THEN
            v_tok := upper((regexp_match(substr(v_logic, v_pos), '^[A-Za-z]+'))[1]);
            v_pos := v_pos + length(v_tok);
            IF v_tok = 'NOT' THEN
                IF NOT v_expect_operand THEN RAISE EXCEPTION 'Filter logic: AND or OR is missing before NOT.' USING ERRCODE = 'CA400'; END IF;
                v_out := v_out || ' NOT ';
            ELSIF v_tok IN ('AND', 'OR') THEN
                IF v_expect_operand THEN RAISE EXCEPTION 'Filter logic: a filter number is missing before %.', v_tok USING ERRCODE = 'CA400'; END IF;
                v_out := v_out || ' ' || v_tok || ' ';
                v_expect_operand := true;
            ELSE
                RAISE EXCEPTION 'Filter logic: only AND, OR, NOT, numbers and parentheses are allowed.' USING ERRCODE = 'CA400';
            END IF;
        ELSE
            RAISE EXCEPTION 'Filter logic: only AND, OR, NOT, numbers and parentheses are allowed.' USING ERRCODE = 'CA400';
        END IF;
    END LOOP;

    IF v_expect_operand THEN RAISE EXCEPTION 'Filter logic ends too early.' USING ERRCODE = 'CA400'; END IF;
    IF v_depth <> 0 THEN RAISE EXCEPTION 'Filter logic: parentheses do not match.' USING ERRCODE = 'CA400'; END IF;
    FOR i IN 1 .. v_n LOOP
        IF NOT v_used[i] THEN
            RAISE EXCEPTION 'Filter logic: filter % is not used.', i USING ERRCODE = 'CA400';
        END IF;
    END LOOP;
    RETURN '(' || v_out || ')';
END;
$$;
