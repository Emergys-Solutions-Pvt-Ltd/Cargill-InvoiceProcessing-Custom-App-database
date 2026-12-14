-- =====================================================================
-- "LATAM_V2".ufn_report_fiscal_label - group value of a fiscal period: 'FY2027' (fiscal-year) or 'FY2027 Q2' (fiscal-quarter)
-- A fiscal year is named after the calendar year in which it ends (fiscal = calendar year while the start month is January).
-- p_start: the period start from ufn_report_period_start. Used by: ufn_report_build (date grouping)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_fiscal_label(p_unit text, p_start date, p_fy_start integer DEFAULT 1)
RETURNS text
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT 'FY' || to_char(fy + interval '11 months', 'YYYY')
           || CASE p_unit WHEN 'fiscal-quarter' THEN ' Q' || (((extract(year FROM p_start)::integer - extract(year FROM fy)::integer) * 12
                                                                + extract(month FROM p_start)::integer - extract(month FROM fy)::integer) / 3 + 1) ELSE '' END
    FROM (SELECT "LATAM_V2".ufn_report_period_start('fiscal-year', p_start, 1, p_fy_start) AS fy) x;
$$;
