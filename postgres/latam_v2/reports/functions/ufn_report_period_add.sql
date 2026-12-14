-- =====================================================================
-- "LATAM_V2".ufn_report_period_add - the start of the period p_k periods after (before when negative) the period starting p_start
-- p_unit: week | month | quarter | year | fiscal-quarter | fiscal-year (p_start is a period start from ufn_report_period_start)
-- Used by: ufn_report_range
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_period_add(p_unit text, p_start date, p_k integer)
RETURNS date
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE p_unit
        WHEN 'week' THEN p_start + 7 * p_k
        ELSE (p_start + make_interval(months => p_k * CASE p_unit WHEN 'month' THEN 1 WHEN 'quarter' THEN 3 WHEN 'fiscal-quarter' THEN 3 ELSE 12 END))::date
    END;
$$;
