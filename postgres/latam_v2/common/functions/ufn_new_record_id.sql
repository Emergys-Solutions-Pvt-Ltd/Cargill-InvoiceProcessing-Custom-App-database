-- =====================================================================
-- "LATAM_V2".ufn_new_record_id - an 18-character "Id" for a row created by the app (not by Salesforce):
-- 'APP' + 15 random base-62 characters, so it can never clash with a Salesforce id.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_new_record_id()
RETURNS varchar(18)
LANGUAGE sql
VOLATILE
AS $$
    SELECT ('APP' || string_agg(substr('0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz',
                                       1 + floor(random() * 62)::int, 1), ''))::varchar(18)
    FROM generate_series(1, 15);
$$;
