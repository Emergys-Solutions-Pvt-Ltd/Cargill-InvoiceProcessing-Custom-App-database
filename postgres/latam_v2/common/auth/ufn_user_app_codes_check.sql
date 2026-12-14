-- =====================================================================
-- "LATAM_V2".ufn_user_app_codes_check - raises CA400 'Unknown application(s): ...' when a code of
-- p_app_codes is not an active application. Codes are the old application codes ('GP', 'sjo', 'rospbu'),
-- matched case-insensitively against application_master.app_code.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_app_codes_check(p_app_codes text[])
RETURNS void
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_unknown text;
BEGIN
    SELECT string_agg(c, ', ') INTO v_unknown
    FROM unnest(coalesce(p_app_codes, '{}')) AS c
    WHERE "LATAM_V2".ufn_app_id(c) IS NULL
       OR upper(c) NOT IN ('GP', 'SJO', 'ROSPBU');   -- the three apps that have an access flag on application_user
    IF v_unknown IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown application(s): %', v_unknown USING ERRCODE = 'CA400';
    END IF;
END;
$$;
