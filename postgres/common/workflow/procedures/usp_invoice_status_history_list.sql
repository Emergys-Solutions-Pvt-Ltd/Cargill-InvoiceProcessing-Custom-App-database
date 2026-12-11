-- =====================================================================
-- app.usp_invoice_status_history_list - status history of an invoice, oldest first
-- Request:  p_app, p_invoice_id
-- Response: SETOF app.udt_invoice_status_history_result (no rows = no moves yet)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_invoice_status_history_list(p_app text, p_invoice_id uuid)
RETURNS SETOF app.udt_invoice_status_history_result
LANGUAGE sql
STABLE
AS $$
    SELECT h.id, h.from_status, h.to_status, h.from_stage, h.to_stage,
           h.from_team_id, ft.name, h.to_team_id, tt.name,
           h.transition_id, h.action_kind, h.acting_role, h.actor_user_id, u.name, h.comment, h.created_at
    FROM app.invoice_status_history h
    LEFT JOIN app.teams ft ON ft.id = h.from_team_id
    LEFT JOIN app.teams tt ON tt.id = h.to_team_id
    LEFT JOIN app_auth.users u ON u.id = h.actor_user_id
    WHERE h.application_id = (app.ufn_workflow_app_resolve(p_app)).id
      AND h.invoice_id = p_invoice_id
    ORDER BY h.created_at, h.id;
$$;
