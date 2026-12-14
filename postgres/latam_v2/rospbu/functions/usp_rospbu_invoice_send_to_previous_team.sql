-- =====================================================================
-- "LATAM_V2".usp_rospbu_invoice_send_to_previous_team - moves a ROSPBU invoice to the previous team (queue)
-- and clears the assigned user (port of rospbu.usp_invoice_send_to_previous_team; same parameters)
-- Request:  p_invoice_code ("Name")
-- Response: udt_rospbu_master_data_option_result (id = team_id, code = team_code, name = team_name).
--           CA404 unknown invoice; CA409 no current team / already the first team.
-- The team is the text picklist "ROSPBU_Team__c": the current team is the team_master row of the ROSPBU app
-- whose team_name (or team_code) equals it; the new value written is the previous team's team_name.
-- Team order: team_master has no sort_order yet (the DB team is adding it), so teams are ordered by
-- team_code (then team_id); switch to sort_order once it exists.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_rospbu_invoice_send_to_previous_team(p_invoice_code text)
RETURNS "LATAM_V2".udt_rospbu_master_data_option_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app_id        uuid := "LATAM_V2".ufn_app_id('ROSPBU');
    v_invoice_id    varchar(18);
    v_team_text     varchar(255);
    v_current       "LATAM_V2".team_master;
    v_previous      "LATAM_V2".team_master;
BEGIN
    SELECT i."Id", i."ROSPBU_Team__c" INTO v_invoice_id, v_team_text
    FROM "LATAM_V2".rospbu_invoice i
    WHERE i."Name" = p_invoice_code AND i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false)
    ORDER BY i."CreatedDate" DESC NULLS LAST, i."Id"
    LIMIT 1
    FOR UPDATE;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    SELECT t.* INTO v_current
    FROM "LATAM_V2".team_master t
    WHERE t.app_id = v_app_id AND t.app_deleted_at IS NULL
      AND (t.team_name = v_team_text OR t.team_code = v_team_text)
    ORDER BY (t.team_name = v_team_text) DESC, t.is_active DESC, t.team_code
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

    UPDATE "LATAM_V2".rospbu_invoice
       SET "ROSPBU_Team__c" = v_previous.team_name, "ROSPBU_Assign_To__c" = NULL, "LastModifiedDate" = now()
     WHERE "Id" = v_invoice_id;

    RETURN ROW(v_previous.team_id, v_previous.team_code, v_previous.team_name, NULL, NULL)
           ::"LATAM_V2".udt_rospbu_master_data_option_result;
END;
$$;
