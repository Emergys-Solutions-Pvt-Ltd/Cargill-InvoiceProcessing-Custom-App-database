-- =====================================================================
-- "LATAM_V2".ufn_report_period_start - first day of the period of p_unit that contains p_day
-- p_unit: week | month | quarter | year | fiscal-quarter | fiscal-year
-- p_week_start: first day of the week (0 = Sunday ... 6); p_fy_start: first month of the fiscal year (1-12)
-- Used by: ufn_report_range, ufn_report_build (date grouping)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_period_start(p_unit text, p_day date, p_week_start integer DEFAULT 1, p_fy_start integer DEFAULT 1)
RETURNS date
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT CASE p_unit
        WHEN 'week'    THEN p_day - ((extract(dow FROM p_day)::integer - p_week_start + 7) % 7)
        WHEN 'month'   THEN date_trunc('month', p_day)::date
        WHEN 'quarter' THEN date_trunc('quarter', p_day)::date
        WHEN 'year'    THEN date_trunc('year', p_day)::date
        WHEN 'fiscal-year' THEN
            make_date(extract(year FROM p_day)::integer - CASE WHEN extract(month FROM p_day)::integer < p_fy_start THEN 1 ELSE 0 END, p_fy_start, 1)
        WHEN 'fiscal-quarter' THEN
            (date_trunc('month', p_day)::date - make_interval(months => ((extract(month FROM p_day)::integer - p_fy_start + 12) % 12) % 3))::date
    END;
$$;
