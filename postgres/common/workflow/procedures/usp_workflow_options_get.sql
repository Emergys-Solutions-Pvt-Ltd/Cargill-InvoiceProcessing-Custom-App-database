-- =====================================================================
-- app.usp_workflow_options_get - the status options a user has on an invoice (Invoice Details status drop-down)
-- Request:  p_app (application code or module slug), p_invoice_id, p_user_id
-- Response: SETOF app.udt_workflow_option_result - the transitions of the user's first matching role
--           (see app.ufn_workflow_options), plus the current status (is_current, transition_id NULL)
--           when app.workflow_settings.always_offer_current_status and no option already leads to it.
-- Errors:   CA404 application / invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_workflow_options_get(p_app text, p_invoice_id uuid, p_user_id uuid)
RETURNS SETOF app.udt_workflow_option_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app       app.applications := app.ufn_workflow_app_resolve(p_app);
    v_invoice   jsonb := app.ufn_workflow_invoice_get(v_app, p_invoice_id);
    v_opts      app.udt_workflow_option_result[];
    v_current   text := v_invoice ->> 'status';
BEGIN
    v_opts := ARRAY(SELECT o FROM app.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o);

    RETURN QUERY SELECT * FROM unnest(v_opts);

    IF coalesce((SELECT ws.always_offer_current_status FROM app.workflow_settings ws WHERE ws.application_id = v_app.id), true)
       AND NOT EXISTS (SELECT 1 FROM unnest(v_opts) o WHERE o.to_status = v_current) THEN
        RETURN QUERY
        SELECT NULL::uuid, NULL::varchar(20), NULL::varchar(40), s.code, s.name, (v_invoice ->> 'stage')::varchar(60),
               (v_invoice ->> 'team_id')::uuid, t.name, '{}'::text[], NULL::varchar(40), true, -1
        FROM app.statuses s
        LEFT JOIN app.teams t ON t.id = (v_invoice ->> 'team_id')::uuid
        WHERE s.code = v_current;
    END IF;
END;
$$;
