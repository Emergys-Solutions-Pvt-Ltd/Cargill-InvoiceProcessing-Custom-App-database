-- =====================================================================
-- app.usp_field_access_get - field access of a user on an invoice (one row per configured field)
-- Request:  p_app, p_invoice_id, p_user_id, p_screen (default invoice_details)
-- Response: SETOF app.udt_field_access_result. Per field the most specific active rule among the user's
--           roles (app.ufn_workflow_user_roles; a GP Super User also gets the owning team's role) wins:
--           role + current status, role, status, neither; ties go to the lower role precedence.
--           Fields with no rule are not returned (treat as READ_ONLY).
-- Errors:   CA404 application / invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_field_access_get(p_app text, p_invoice_id uuid, p_user_id uuid, p_screen text DEFAULT 'invoice_details')
RETURNS SETOF app.udt_field_access_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app       app.applications := app.ufn_workflow_app_resolve(p_app);
    v_invoice   jsonb := app.ufn_workflow_invoice_get(v_app, p_invoice_id);
BEGIN
    RETURN QUERY
    WITH roles AS (
        SELECT r.id, r.precedence FROM app.ufn_workflow_user_roles(v_app.id, v_invoice, p_user_id) r
        UNION
        SELECT o.id, su.precedence
        FROM app.ufn_workflow_user_roles(v_app.id, v_invoice, p_user_id) su
        JOIN app.workflow_roles o ON o.application_id = v_app.id AND o.role_kind = 'TEAM' AND o.is_active
                                 AND o.team_id = (v_invoice ->> 'team_id')::uuid
        WHERE su.role_kind = 'SUPER_USER' AND su.inherits_owner_team_rules
    ), role_rank AS (
        SELECT id, min(precedence) AS precedence FROM roles GROUP BY id
    ), state AS (
        SELECT s.id FROM app.workflow_states s
        WHERE s.application_id = v_app.id AND s.kind = 'STATUS' AND s.status_code = v_invoice ->> 'status'
    ), ranked AS (
        SELECT f.field_key, f.access,
               row_number() OVER (PARTITION BY lower(f.field_key)
                                  ORDER BY (f.role_id IS NOT NULL) DESC, (f.state_id IS NOT NULL) DESC,
                                           r.precedence NULLS LAST, f.id) AS rn
        FROM app.field_access_rules f
        LEFT JOIN role_rank r ON r.id = f.role_id
        WHERE f.application_id = v_app.id AND f.is_active AND lower(f.screen) = lower(coalesce(p_screen, 'invoice_details'))
          AND (f.role_id IS NULL OR r.id IS NOT NULL)
          AND (f.state_id IS NULL OR f.state_id IN (SELECT id FROM state))
    )
    SELECT field_key, access FROM ranked WHERE rn = 1 ORDER BY field_key;
END;
$$;
