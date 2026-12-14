-- =====================================================================
-- "LATAM_V2".ufn_user_name - display name of an app user stored as text in a Salesforce user column
-- (application_user.user_id::text); NULL when the text is not an app user id.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_name(p_user_ref text)
RETURNS varchar(255)
LANGUAGE sql
STABLE
AS $$
    SELECT u.user_name FROM "LATAM_V2".application_user u
    WHERE p_user_ref ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
      AND u.user_id = p_user_ref::uuid;
$$;
