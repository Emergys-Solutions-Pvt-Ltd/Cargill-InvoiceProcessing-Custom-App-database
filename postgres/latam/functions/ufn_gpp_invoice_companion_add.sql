-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_gpp_invoice_companion_add - makes the missing companion rows (gp_invoice_app) for the given Salesforce invoice Ids of gp_invoice:
-- main module of the app, team from the owner queue, stage, assigned / created / updated user via app_auth_users.sf_user_id (NULL when no match). Existing rows are kept.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_gpp_invoice_companion_add(p_ids text[])
RETURNS integer
LANGUAGE plpgsql
AS $$
DECLARE
    v_module uuid := (SELECT m.id FROM latam.app_modules m JOIN latam.app_applications ap ON ap.id = m.application_id
                      WHERE ap.db_schema = 'gpp' ORDER BY (m.slug = ap.code) DESC, m.slug LIMIT 1);
    v_count  integer;
BEGIN
    INSERT INTO latam.gp_invoice_app (sf_id, module_id, team_id, stage, assigned_user_id, created_by, updated_by)
    SELECT s.id, v_module, latam.ufn_lf_team_id(s.ownerid), s.bmcrf_gp_stage__c, latam.ufn_lf_user_id(s.bmcrf_assigned_user__c),
           latam.ufn_lf_user_id(s.createdbyid), latam.ufn_lf_user_id(s.lastmodifiedbyid)
    FROM latam.gp_invoice s
    WHERE s.id = ANY (p_ids)
    ON CONFLICT (sf_id) DO NOTHING;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    RETURN v_count;
END;
$$;
