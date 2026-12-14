-- =====================================================================
-- "LATAM_V2".ufn_report_apply_overrides - a report definition with the run-time changes of the run page applied
-- (Salesforce: change the unlocked filters, time frame, "Show", grouping on the run page without saving the report)
-- Request:  p_definition  the saved definition (v1 or v2)
--           p_overrides   NULL or an object; every key is optional:
--             "filters": { "<filter id or 1-based position>": { "value": <string|list>, "operator": "<operator>" } }
--                        only filters that are not "unlocked": false
--             "extraFilters": [ { "field", "operator", "value" } ]   added filters (all must match, together with the saved logic)
--             "show", "dateField", "range", "rangeN", "from", "to", "groupings", "sortBy", "sortDir", "format",
--             "showDetails", "subtotals", "grandTotal"        replace the same key of the definition
-- Response: the changed definition (it is not saved; ufn_report_build validates it)
-- Errors:   CA400 overrides not an object, unknown filter, locked filter
-- Used by: usp_report_run
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_apply_overrides(p_definition jsonb, p_overrides jsonb)
RETURNS jsonb
LANGUAGE plpgsql
IMMUTABLE
AS $$
DECLARE
    v_def     jsonb := coalesce(p_definition, '{}'::jsonb);
    v_filters jsonb := CASE WHEN jsonb_typeof(v_def->'filters') = 'array' THEN v_def->'filters' ELSE '[]'::jsonb END;
    v_new     jsonb := '[]'::jsonb;
    v_f       jsonb;
    v_o       jsonb;
    v_key     text;
    v_idx     integer;
    v_cnt     integer := 0;
    v_extra   jsonb;
    v_n       integer;
    v_logic   text;
BEGIN
    IF p_overrides IS NULL OR p_overrides = 'null'::jsonb THEN
        RETURN v_def;
    END IF;
    IF jsonb_typeof(p_overrides) <> 'object' THEN
        RAISE EXCEPTION 'The run-time changes must be an object.' USING ERRCODE = 'CA400';
    END IF;

    IF p_overrides ? 'filters' AND jsonb_typeof(p_overrides->'filters') = 'object' THEN
        -- every key must name a filter
        FOR v_key IN SELECT jsonb_object_keys(p_overrides->'filters') LOOP
            IF NOT EXISTS (
                SELECT 1 FROM jsonb_array_elements(v_filters) WITH ORDINALITY e(f, n)
                WHERE e.n::text = v_key OR e.f->>'id' = v_key) THEN
                RAISE EXCEPTION 'The report has no filter ''%''.', v_key USING ERRCODE = 'CA400';
            END IF;
        END LOOP;
        FOR v_f, v_idx IN SELECT e.f, e.n::integer FROM jsonb_array_elements(v_filters) WITH ORDINALITY e(f, n) ORDER BY e.n LOOP
            v_o := coalesce(p_overrides->'filters'->(v_idx::text), p_overrides->'filters'->(v_f->>'id'));
            IF v_o IS NOT NULL THEN
                IF jsonb_typeof(v_o) <> 'object' THEN
                    RAISE EXCEPTION 'The run-time change of filter % must be an object.', v_idx USING ERRCODE = 'CA400';
                END IF;
                IF coalesce((v_f->>'unlocked')::boolean, true) = false THEN
                    RAISE EXCEPTION 'Filter % is locked.', v_idx USING ERRCODE = 'CA400';
                END IF;
                IF v_o ? 'value'    THEN v_f := jsonb_set(v_f, '{value}', v_o->'value'); END IF;
                IF v_o ? 'operator' THEN v_f := jsonb_set(v_f, '{operator}', v_o->'operator'); END IF;
            END IF;
            v_new := v_new || jsonb_build_array(v_f);
        END LOOP;
        v_filters := v_new;
    ELSIF p_overrides ? 'filters' AND jsonb_typeof(p_overrides->'filters') <> 'null' THEN
        RAISE EXCEPTION 'The run-time filters must be an object.' USING ERRCODE = 'CA400';
    END IF;

    IF p_overrides ? 'extraFilters' AND jsonb_typeof(p_overrides->'extraFilters') = 'array' THEN
        v_n := jsonb_array_length(v_filters);
        v_cnt := jsonb_array_length(p_overrides->'extraFilters');
        IF v_cnt > 0 THEN
            v_filters := v_filters || (p_overrides->'extraFilters');
            v_logic := nullif(btrim(v_def->>'filterLogic'), '');
            IF v_logic IS NOT NULL THEN
                v_def := jsonb_set(v_def, '{filterLogic}', to_jsonb('(' || v_logic || ') AND ' ||
                    (SELECT string_agg((v_n + g)::text, ' AND ') FROM generate_series(1, v_cnt) g)));
            END IF;
        END IF;
    ELSIF p_overrides ? 'extraFilters' AND jsonb_typeof(p_overrides->'extraFilters') NOT IN ('null') THEN
        RAISE EXCEPTION 'The extra filters must be a list.' USING ERRCODE = 'CA400';
    END IF;
    v_def := jsonb_set(v_def, '{filters}', v_filters);

    FOREACH v_key IN ARRAY ARRAY['show', 'dateField', 'range', 'rangeN', 'from', 'to', 'groupings', 'sortBy', 'sortDir',
                                 'format', 'showDetails', 'subtotals', 'grandTotal'] LOOP
        IF p_overrides ? v_key THEN
            v_def := jsonb_set(v_def, ARRAY[v_key], p_overrides->v_key);
            IF v_key = 'groupings' THEN v_def := v_def - 'groupBy'; END IF;
        END IF;
    END LOOP;
    RETURN v_def;
END;
$$;
