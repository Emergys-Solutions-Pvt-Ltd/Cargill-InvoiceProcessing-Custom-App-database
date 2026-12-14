-- GENERATED from common/invoices/templates/procedures/usp_invoice_send_to_previous_team.sql.tpl by tools/generate-app-invoice-sql.cjs - do not edit.
-- =====================================================================
-- latam_v3.usp_rospbu_invoice_send_to_previous_team - ROSPBU Invoice Details "Send to previous team"
-- Moves the invoice back one step in the team (queue) sequence: the active team ordered
-- just before the current one by (sort_order, id) - see Settings > Configuration > Teams.
-- The assigned user is cleared, since the invoice now belongs to another queue.
-- Request:  p_invoice_code
-- Response: latam_v3.udt_master_data_option_result - the team the invoice is now in
-- DEPRECATED (phase 1, D3): walks the global team order. Use latam_v3.usp_invoice_transition (action PREVIOUS_TEAM).
-- Errors:   CA404 invoice not found
--           CA409 invoice has no team yet, or is already with the first team
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_rospbu_invoice_send_to_previous_team(p_invoice_code text)
RETURNS latam_v3.udt_master_data_option_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id    uuid;
    v_current       latam_v3.app_teams;
    v_previous      latam_v3.app_teams;
BEGIN
    SELECT i.id INTO v_invoice_id FROM latam_v3.rospbu_invoices i WHERE i.invoice_code = p_invoice_code FOR UPDATE;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;

    SELECT t.* INTO v_current FROM latam_v3.app_teams t JOIN latam_v3.rospbu_invoices i ON i.team_id = t.id WHERE i.id = v_invoice_id;
    IF v_current.id IS NULL THEN
        RAISE EXCEPTION 'This invoice is not assigned to a team yet.' USING ERRCODE = 'CA409';
    END IF;

    SELECT t.* INTO v_previous
    FROM latam_v3.app_teams t
    WHERE t.is_active AND (t.sort_order, t.id) < (v_current.sort_order, v_current.id)
    ORDER BY t.sort_order DESC, t.id DESC
    LIMIT 1;
    IF v_previous.id IS NULL THEN
        RAISE EXCEPTION 'The invoice is already with the first team (%).', v_current.name USING ERRCODE = 'CA409';
    END IF;

    UPDATE latam_v3.rospbu_invoices
       SET team_id = v_previous.id, assigned_user_id = NULL, updated_at = now(),
           row_version = row_version + 1
     WHERE id = v_invoice_id;

    RETURN ROW(v_previous.id, v_previous.code, v_previous.name, NULL, NULL)::latam_v3.udt_master_data_option_result;
END;
$$;
