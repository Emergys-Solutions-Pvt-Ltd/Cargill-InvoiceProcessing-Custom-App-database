-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_user_ref - app user id -> the value written to a Salesforce user lookup field: the user's sf_user_id, else the app uuid as text.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_user_ref(p uuid)
RETURNS text LANGUAGE sql STABLE AS $$
    SELECT CASE WHEN p IS NULL THEN NULL
                ELSE coalesce((SELECT u.sf_user_id FROM latam.app_auth_users u WHERE u.id = p), p::text) END
$$;
