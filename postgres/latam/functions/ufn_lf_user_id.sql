-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_user_id - a Salesforce user lookup value -> app user id: by app_auth_users.sf_user_id, else the value itself when it is an app user uuid; NULL when no match.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_user_id(p text)
RETURNS uuid LANGUAGE sql STABLE AS $$
    SELECT u.id FROM latam.app_auth_users u
    WHERE u.sf_user_id = btrim(p) OR u.id = latam.ufn_lf_try_uuid(p)
    ORDER BY (u.sf_user_id = btrim(p)) DESC NULLS LAST
    LIMIT 1
$$;
