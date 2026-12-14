-- =====================================================================
-- "LATAM_V2".usp_sjo_invoice_send_to_previous_team - moves an SJO invoice to the previous team of the queue and
-- clears its assigned user (port of sjo.usp_invoice_send_to_previous_team).
-- Team = "SJO_Team__c" (picklist text) matched to an active team_master row of the SJO app by team_name, then
-- team_code. Queue order: team_master has no sort_order yet (the DB team is adding it), so teams are ordered by
-- team_code (then team_id); replace with (sort_order, team_id) once the column exists.
-- Stored: "SJO_Team__c" = previous team's team_name, "SJO_Assign_To__c" = NULL, "LastModifiedDate" = now().
-- Request:  p_invoice_code ("Name")
-- Response: "LATAM_V2".udt_sjo_team_option_result (id = team_id, code = team_code, name = team_name)
-- Errors:   CA404 invoice not found, CA409 no team / already the first team
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_invoice_send_to_previous_team(p_invoice_code text)
RETURNS "LATAM_V2".udt_sjo_team_option_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app_id      uuid := "LATAM_V2".ufn_app_id('SJO');
    v_invoice_id  varchar(18);
    v_team_text   text;
    v_current     "LATAM_V2".team_master;
    v_previous    "LATAM_V2".team_master;
BEGIN
    SELECT i."Id", nullif(btrim(i."SJO_Team__c"), '') INTO v_invoice_id, v_team_text
    FROM "LATAM_V2".sjo_invoice i
    WHERE i."Name" = p_invoice_code AND i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false)
    ORDER BY i."Id" LIMIT 1
    FOR UPDATE;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    SELECT t.* INTO v_current
    FROM "LATAM_V2".team_master t
    WHERE t.app_id = v_app_id AND t.is_active AND t.app_deleted_at IS NULL
      AND (lower(t.team_name) = lower(v_team_text) OR lower(t.team_code) = lower(v_team_text))
    ORDER BY (lower(t.team_name) = lower(v_team_text)) DESC, t.team_code
    LIMIT 1;
    IF v_current.team_id IS NULL THEN
        RAISE EXCEPTION 'This invoice is not assigned to a team yet.' USING ERRCODE = 'CA409';
    END IF;

    SELECT t.* INTO v_previous
    FROM "LATAM_V2".team_master t
    WHERE t.app_id = v_app_id AND t.is_active AND t.app_deleted_at IS NULL
      AND (t.team_code, t.team_id) < (v_current.team_code, v_current.team_id)
    ORDER BY t.team_code DESC, t.team_id DESC
    LIMIT 1;
    IF v_previous.team_id IS NULL THEN
        RAISE EXCEPTION 'The invoice is already with the first team (%).', v_current.team_name USING ERRCODE = 'CA409';
    END IF;

    UPDATE "LATAM_V2".sjo_invoice
       SET "SJO_Team__c" = v_previous.team_name, "SJO_Assign_To__c" = NULL, "LastModifiedDate" = now()
     WHERE "Id" = v_invoice_id;

    RETURN ROW(v_previous.team_id, v_previous.team_code, v_previous.team_name, NULL, NULL)::"LATAM_V2".udt_sjo_team_option_result;
END;
$$;
