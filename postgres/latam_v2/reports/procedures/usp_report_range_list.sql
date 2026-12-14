-- =====================================================================
-- "LATAM_V2".usp_report_range_list - the time frame ranges of the report builder / run page (Salesforce "Range" list), with the
-- fiscal ranges and the Next N / Current-and-Previous / Current-and-Next variants.
-- Request:  p_user_id  optional: the user, so d_from / d_to use that user's week start (users.preferences.language, see
--                      ufn_report_user_week_start); NULL = the default week start
-- Response: SETOF "LATAM_V2".udt_report_range_result in display order, grouped by group_name. d_from / d_to = the range today
--           (NULL for all-time, custom and the ranges that need N). A preset with fixed_n (Previous 2 FY ...) is range_key with rangeN = fixed_n.
--           The fiscal year starts in the month of setting fiscal_year_start_month (default 1: fiscal = calendar year).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_report_range_list(p_user_id uuid DEFAULT NULL)
RETURNS SETOF "LATAM_V2".udt_report_range_result
LANGUAGE sql
STABLE
AS $$
    SELECT v.k, v.l, v.n, v.c, v.o, v.fx, v.g,
           CASE WHEN v.go THEN ("LATAM_V2".ufn_report_range(v.k, v.fx, current_date, "LATAM_V2".ufn_report_user_week_start(p_user_id))).d_from END,
           CASE WHEN v.go THEN ("LATAM_V2".ufn_report_range(v.k, v.fx, current_date, "LATAM_V2".ufn_report_user_week_start(p_user_id))).d_to END
    FROM (VALUES
        ('all-time', 'All Time', false, false, NULL, 'Custom', 10),
        ('custom', 'Custom', false, true, NULL, 'Custom', 20),
        ('yesterday', 'Yesterday', false, false, NULL, 'Day', 30),
        ('today', 'Today', false, false, NULL, 'Day', 40),
        ('tomorrow', 'Tomorrow', false, false, NULL, 'Day', 50),
        ('this-week', 'Current Week', false, false, NULL, 'Week', 60),
        ('last-week', 'Previous Week', false, false, NULL, 'Week', 70),
        ('next-week', 'Next Week', false, false, NULL, 'Week', 80),
        ('current-and-previous-week', 'Current and Previous Week', false, false, NULL, 'Week', 90),
        ('current-and-next-week', 'Current and Next Week', false, false, NULL, 'Week', 100),
        ('this-month', 'Current Month', false, false, NULL, 'Month', 110),
        ('last-month', 'Previous Month', false, false, NULL, 'Month', 120),
        ('next-month', 'Next Month', false, false, NULL, 'Month', 130),
        ('current-and-previous-month', 'Current and Previous Month', false, false, NULL, 'Month', 140),
        ('current-and-next-month', 'Current and Next Month', false, false, NULL, 'Month', 150),
        ('this-quarter', 'Current Quarter', false, false, NULL, 'Quarter', 160),
        ('last-quarter', 'Previous Quarter', false, false, NULL, 'Quarter', 170),
        ('next-quarter', 'Next Quarter', false, false, NULL, 'Quarter', 180),
        ('current-and-previous-quarter', 'Current and Previous Quarter', false, false, NULL, 'Quarter', 190),
        ('current-and-next-quarter', 'Current and Next Quarter', false, false, NULL, 'Quarter', 200),
        ('this-year', 'Current Year', false, false, NULL, 'Year', 210),
        ('last-year', 'Previous Year', false, false, NULL, 'Year', 220),
        ('next-year', 'Next Year', false, false, NULL, 'Year', 230),
        ('current-and-previous-year', 'Current and Previous Year', false, false, NULL, 'Year', 240),
        ('current-and-next-year', 'Current and Next Year', false, false, NULL, 'Year', 250),
        ('this-fiscal-quarter', 'Current FQ', false, false, NULL, 'Fiscal Quarter', 260),
        ('last-fiscal-quarter', 'Previous FQ', false, false, NULL, 'Fiscal Quarter', 270),
        ('n-fiscal-quarters-ago', 'Previous 2 FQ', false, false, 2, 'Fiscal Quarter', 280),
        ('next-fiscal-quarter', 'Next FQ', false, false, NULL, 'Fiscal Quarter', 290),
        ('current-and-previous-fiscal-quarter', 'Current and Previous FQ', false, false, NULL, 'Fiscal Quarter', 300),
        ('current-and-next-fiscal-quarter', 'Current and Next FQ', false, false, NULL, 'Fiscal Quarter', 310),
        ('this-fiscal-year', 'Current FY', false, false, NULL, 'Fiscal Year', 320),
        ('last-fiscal-year', 'Previous FY', false, false, NULL, 'Fiscal Year', 330),
        ('n-fiscal-years-ago', 'Previous 2 FY', false, false, 2, 'Fiscal Year', 340),
        ('next-fiscal-year', 'Next FY', false, false, NULL, 'Fiscal Year', 350),
        ('current-and-previous-fiscal-year', 'Current and Previous FY', false, false, NULL, 'Fiscal Year', 360),
        ('current-and-next-fiscal-year', 'Current and Next FY', false, false, NULL, 'Fiscal Year', 370),
        ('last-7-days', 'Last 7 Days', false, false, NULL, 'Days', 380),
        ('last-30-days', 'Last 30 Days', false, false, NULL, 'Days', 390),
        ('last-60-days', 'Last 60 Days', false, false, NULL, 'Days', 400),
        ('last-90-days', 'Last 90 Days', false, false, NULL, 'Days', 410),
        ('last-120-days', 'Last 120 Days', false, false, NULL, 'Days', 420),
        ('next-7-days', 'Next 7 Days', false, false, NULL, 'Days', 430),
        ('next-30-days', 'Next 30 Days', false, false, NULL, 'Days', 440),
        ('next-60-days', 'Next 60 Days', false, false, NULL, 'Days', 450),
        ('next-90-days', 'Next 90 Days', false, false, NULL, 'Days', 460),
        ('next-120-days', 'Next 120 Days', false, false, NULL, 'Days', 470),
        ('last-n-days', 'Last N Days', true, false, NULL, 'Last / Next N', 480),
        ('next-n-days', 'Next N Days', true, false, NULL, 'Last / Next N', 490),
        ('last-n-weeks', 'Last N Weeks', true, false, NULL, 'Last / Next N', 500),
        ('next-n-weeks', 'Next N Weeks', true, false, NULL, 'Last / Next N', 510),
        ('last-n-months', 'Last N Months', true, false, NULL, 'Last / Next N', 520),
        ('next-n-months', 'Next N Months', true, false, NULL, 'Last / Next N', 530),
        ('last-n-quarters', 'Last N Quarters', true, false, NULL, 'Last / Next N', 540),
        ('next-n-quarters', 'Next N Quarters', true, false, NULL, 'Last / Next N', 550),
        ('last-n-years', 'Last N Years', true, false, NULL, 'Last / Next N', 560),
        ('next-n-years', 'Next N Years', true, false, NULL, 'Last / Next N', 570),
        ('last-n-fiscal-quarters', 'Last N Fiscal Quarters', true, false, NULL, 'Last / Next N', 580),
        ('next-n-fiscal-quarters', 'Next N Fiscal Quarters', true, false, NULL, 'Last / Next N', 590),
        ('last-n-fiscal-years', 'Last N Fiscal Years', true, false, NULL, 'Last / Next N', 600),
        ('next-n-fiscal-years', 'Next N Fiscal Years', true, false, NULL, 'Last / Next N', 610),
        ('n-days-ago', 'N Days Ago', true, false, NULL, 'N Ago', 620),
        ('n-weeks-ago', 'N Weeks Ago', true, false, NULL, 'N Ago', 630),
        ('n-months-ago', 'N Months Ago', true, false, NULL, 'N Ago', 640),
        ('n-quarters-ago', 'N Quarters Ago', true, false, NULL, 'N Ago', 650),
        ('n-years-ago', 'N Years Ago', true, false, NULL, 'N Ago', 660),
        ('n-fiscal-quarters-ago', 'N Fiscal Quarters Ago', true, false, NULL, 'N Ago', 670),
        ('n-fiscal-years-ago', 'N Fiscal Years Ago', true, false, NULL, 'N Ago', 680)
    ) AS x(k, l, n, c, fx, g, o)
    CROSS JOIN LATERAL (SELECT x.k, x.l, x.n, x.c, x.fx, x.g, x.o, (NOT x.n AND NOT x.c AND x.k <> 'all-time') OR x.fx IS NOT NULL AS go) v
    ORDER BY v.o;
$$;
