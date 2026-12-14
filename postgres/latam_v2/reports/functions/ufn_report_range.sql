-- =====================================================================
-- "LATAM_V2".ufn_report_range - the first and last day of a time frame range (report time frame, relative filter values)
-- Request:  p_key   range key (lower case, dashes): all-time | today | yesterday | tomorrow
--                   | this-<unit> | last-<unit> | next-<unit>                       (the current / previous / next unit)
--                   | current-and-previous-<unit> | current-and-next-<unit>
--                   | last-n-<units> | next-n-<units>                               (use p_n: n complete units before / after the current one)
--                   | n-<units>-ago                                                  (use p_n: the one unit n units ago; days: n days ago)
--                   | last-7-days | last-30-days | next-90-days ... (any number)     (last-N-days: the N days up to and including today)
--           <unit> = week | month | quarter | year | fiscal-quarter | fiscal-year;  <units> = days | weeks | months | quarters | years |
--                    fiscal-quarters | fiscal-years
--           p_n     the n of the n-keys, p_today the reference day (default: the database's current date)
--           p_week_start  first day of the week, 0 = Sunday ... 6 (default: setting default_week_start = Monday; pass
--                         ufn_report_user_week_start(user) to follow the user's locale like Salesforce)
--           p_fy_start    first month of the fiscal year, 1-12 (default: setting fiscal_year_start_month = 1, fiscal = calendar year)
-- Response: d_from, d_to (both NULL for all-time).  next-N-days = the N days after today.
-- Errors:   CA400 unknown key, n missing or not 1-1000
-- Used by: "LATAM_V2".ufn_report_build, "LATAM_V2".ufn_report_condition, usp_report_range_list
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_range(
    p_key         text,
    p_n           integer DEFAULT NULL,
    p_today       date    DEFAULT current_date,
    p_week_start  integer DEFAULT NULL,
    p_fy_start    integer DEFAULT NULL,
    OUT d_from date,
    OUT d_to   date
)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_key   text := lower(btrim(coalesce(p_key, '')));
    v_m     text[];
    v_unit  text;
    v_n     integer;
    v_s     date;
    v_ws    integer := coalesce(p_week_start, "LATAM_V2".ufn_report_setting('default_week_start', '1')::integer);
    v_fy    integer := coalesce(p_fy_start, "LATAM_V2".ufn_report_setting('fiscal_year_start_month', '1')::integer);
BEGIN
    IF v_key IN ('', 'all-time') THEN
        RETURN;
    ELSIF v_key = 'today'     THEN d_from := p_today;     d_to := p_today;     RETURN;
    ELSIF v_key = 'yesterday' THEN d_from := p_today - 1; d_to := p_today - 1; RETURN;
    ELSIF v_key = 'tomorrow'  THEN d_from := p_today + 1; d_to := p_today + 1; RETURN;
    END IF;

    -- n-days-ago / n-<units>-ago
    v_m := regexp_match(v_key, '^n-(day|week|month|quarter|year|fiscal-quarter|fiscal-year)s?-ago$');
    IF v_m IS NOT NULL THEN
        IF p_n IS NULL OR p_n NOT BETWEEN 0 AND 100000 THEN
            RAISE EXCEPTION 'The range ''%'' needs a number n.', v_key USING ERRCODE = 'CA400';
        END IF;
        IF v_m[1] = 'day' THEN d_from := p_today - p_n; d_to := d_from; RETURN; END IF;
        v_s := "LATAM_V2".ufn_report_period_add(v_m[1], "LATAM_V2".ufn_report_period_start(v_m[1], p_today, v_ws, v_fy), -p_n);
        d_from := v_s; d_to := "LATAM_V2".ufn_report_period_add(v_m[1], v_s, 1) - 1;
        RETURN;
    END IF;

    -- this / last / next  <unit>
    v_m := regexp_match(v_key, '^(this|last|next)-(week|month|quarter|year|fiscal-quarter|fiscal-year)$');
    IF v_m IS NOT NULL THEN
        v_unit := v_m[2];
        v_s := "LATAM_V2".ufn_report_period_start(v_unit, p_today, v_ws, v_fy);
        IF v_m[1] = 'last' THEN v_s := "LATAM_V2".ufn_report_period_add(v_unit, v_s, -1); END IF;
        IF v_m[1] = 'next' THEN v_s := "LATAM_V2".ufn_report_period_add(v_unit, v_s, 1); END IF;
        d_from := v_s; d_to := "LATAM_V2".ufn_report_period_add(v_unit, v_s, 1) - 1;
        RETURN;
    END IF;

    -- current-and-previous / current-and-next  <unit>
    v_m := regexp_match(v_key, '^current-and-(previous|next)-(week|month|quarter|year|fiscal-quarter|fiscal-year)$');
    IF v_m IS NOT NULL THEN
        v_unit := v_m[2];
        v_s := "LATAM_V2".ufn_report_period_start(v_unit, p_today, v_ws, v_fy);
        IF v_m[1] = 'previous' THEN
            d_from := "LATAM_V2".ufn_report_period_add(v_unit, v_s, -1); d_to := "LATAM_V2".ufn_report_period_add(v_unit, v_s, 1) - 1;
        ELSE
            d_from := v_s; d_to := "LATAM_V2".ufn_report_period_add(v_unit, v_s, 2) - 1;
        END IF;
        RETURN;
    END IF;

    -- last-30-days, next-7-days (a number in the key)
    v_m := regexp_match(v_key, '^(last|next)-([0-9]{1,4})-days$');
    IF v_m IS NOT NULL THEN
        v_n := v_m[2]::integer;
        IF v_n < 1 THEN RAISE EXCEPTION 'Unknown time frame range ''%''.', v_key USING ERRCODE = 'CA400'; END IF;
        IF v_m[1] = 'last' THEN d_from := p_today - (v_n - 1); d_to := p_today;
        ELSE d_from := p_today + 1; d_to := p_today + v_n; END IF;
        RETURN;
    END IF;

    -- last-n-<units> / next-n-<units> with p_n
    v_m := regexp_match(v_key, '^(last|next)-n-(days|weeks|months|quarters|years|fiscal-quarters|fiscal-years)$');
    IF v_m IS NOT NULL THEN
        IF p_n IS NULL OR p_n NOT BETWEEN 1 AND 1000 THEN
            RAISE EXCEPTION 'The range ''%'' needs a number n between 1 and 1000.', v_key USING ERRCODE = 'CA400';
        END IF;
        v_unit := regexp_replace(v_m[2], 's$', '');
        IF v_unit = 'day' THEN
            IF v_m[1] = 'last' THEN d_from := p_today - (p_n - 1); d_to := p_today;
            ELSE d_from := p_today + 1; d_to := p_today + p_n; END IF;
            RETURN;
        END IF;
        v_s := "LATAM_V2".ufn_report_period_start(v_unit, p_today, v_ws, v_fy);
        IF v_m[1] = 'last' THEN
            d_from := "LATAM_V2".ufn_report_period_add(v_unit, v_s, -p_n); d_to := v_s - 1;
        ELSE
            d_from := "LATAM_V2".ufn_report_period_add(v_unit, v_s, 1); d_to := "LATAM_V2".ufn_report_period_add(v_unit, v_s, p_n + 1) - 1;
        END IF;
        RETURN;
    END IF;

    RAISE EXCEPTION 'Unknown time frame range ''%''.', v_key USING ERRCODE = 'CA400';
END;
$$;
