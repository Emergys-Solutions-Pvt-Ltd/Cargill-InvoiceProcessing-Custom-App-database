-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_sjo_invoice_companion_add - makes the missing companion rows (sjo_invoice_app) for the given Salesforce invoice Ids of sjo_invoice:
-- main module of the app, team from the owner queue or the team field, assigned / created / updated user via app_auth_users.sf_user_id (NULL when no match). Existing rows are kept.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_sjo_invoice_companion_add(p_ids text[])
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_module uuid := (SELECT m.id FROM latam.app_modules m JOIN latam.app_applications ap ON ap.id = m.application_id
                      WHERE ap.db_schema = 'sjo' ORDER BY (m.slug = ap.code) DESC, m.slug LIMIT 1);
    v_count  integer;
BEGIN
    INSERT INTO latam.sjo_invoice_app (sf_id, module_id, team_id, assigned_user_id, created_by, updated_by)
    SELECT s.id, v_module, coalesce(latam.ufn_lf_team_id(s.ownerid), latam.ufn_lf_ref_id('team', s.sjo_team__c)), latam.ufn_lf_user_id(s.sjo_assign_to__c),
           latam.ufn_lf_user_id(s.createdbyid), latam.ufn_lf_user_id(s.lastmodifiedbyid)
    FROM latam.sjo_invoice s
    WHERE s.id = ANY (p_ids)
    ON CONFLICT (sf_id) DO NOTHING;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$;
