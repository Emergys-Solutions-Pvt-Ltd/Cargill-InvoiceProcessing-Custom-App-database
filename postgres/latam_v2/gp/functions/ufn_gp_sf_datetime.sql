-- =====================================================================
-- "LATAM_V2".ufn_gp_sf_datetime - timestamptz -> the text form Salesforce uses for Date/Time fields
-- ('YYYY-MM-DDTHH:MI:SS.000+0000', UTC); used when the app writes a GP Date/Time column (varchar 255).
-- Request:  p_value timestamptz   Response: varchar(255) (NULL for NULL)
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_gp_sf_datetime(p_value timestamptz)
RETURNS varchar(255)
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT to_char(p_value AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"')::varchar(255);
$$;
