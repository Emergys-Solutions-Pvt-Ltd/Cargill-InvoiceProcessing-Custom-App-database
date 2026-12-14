-- =====================================================================
-- "LATAM_V2".usp_gp_invoice_send_to_previous_team - move a GP invoice back to the previous team
-- (old gpp.usp_invoice_send_to_previous_team)
-- Request:  p_invoice_code ("Name")
-- Response: "LATAM_V2".udt_gp_master_data_option_result (the new team) - never returned yet, see below
-- NOT AVAILABLE YET: gp_invoice has no column holding the app team (the old gpp_invoices.team_id -> app.teams).
-- The closest Salesforce fields are the record owner queue ("OwnerId" / formula "BMCRF_Current_Owner__c") and
-- the "BMCRF_GP_Stage__c" picklist, but neither links to team_master and team_master has no team order, so the
-- previous team cannot be determined. The function keeps the old API and errors:
-- Errors:   CA404 invoice not found; CA409 'Send to previous team is not available for GP yet.'
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_invoice_send_to_previous_team(p_invoice_code text)
RETURNS "LATAM_V2".udt_gp_master_data_option_result
LANGUAGE plpgsql
AS $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM "LATAM_V2".vw_gp_invoice_summary v WHERE v.invoice_code = p_invoice_code) THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    RAISE EXCEPTION 'Send to previous team is not available for GP yet.' USING ERRCODE = 'CA409';
END;
$$;
