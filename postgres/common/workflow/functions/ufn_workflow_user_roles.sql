-- =====================================================================
-- latam_v3.ufn_workflow_user_roles - the active workflow roles p_user_id holds on an invoice, by precedence
--   TEAM / SUPER_USER: member of the role's team in any module of the application (latam_v3.app_team_members,
--                      by user_id, or by e-mail when the member row has no user_id)
--   ASSIGNEE:          the invoice's assigned_user_id (ASSIGNED_USER) or latam_v3.app_invoice_assignees row (INVOICE_ASSIGNEE)
--   ANY_USER:          always. SYSTEM roles are never returned.
-- Returns nothing for an unknown or suspended user.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_workflow_user_roles(p_application_id uuid, p_invoice jsonb, p_user_id uuid)
RETURNS SETOF latam_v3.app_workflow_roles
LANGUAGE sql
STABLE
AS $$
    WITH u AS (
        SELECT id, email FROM latam_v3.app_auth_users WHERE id = p_user_id AND status = 'Active'
    ), teams AS (
        SELECT DISTINCT tm.team_id
        FROM latam_v3.app_team_members tm
        JOIN latam_v3.app_modules m ON m.id = tm.module_id
        JOIN u ON tm.user_id = u.id OR (tm.user_id IS NULL AND lower(tm.email) = lower(u.email))
        WHERE m.application_id = p_application_id
    )
    SELECT r.*
    FROM latam_v3.app_workflow_roles r
    CROSS JOIN u
    WHERE r.application_id = p_application_id
      AND r.is_active
      AND (   (r.role_kind IN ('TEAM', 'SUPER_USER') AND r.team_id IN (SELECT team_id FROM teams))
           OR (r.role_kind = 'ASSIGNEE' AND r.assignee_source = 'ASSIGNED_USER'
               AND (p_invoice ->> 'assigned_user_id')::uuid = u.id)
           OR (r.role_kind = 'ASSIGNEE' AND r.assignee_source = 'INVOICE_ASSIGNEE'
               AND EXISTS (SELECT 1 FROM latam_v3.app_invoice_assignees ia
                           WHERE ia.application_id = p_application_id AND ia.role_id = r.id
                             AND ia.invoice_id = (p_invoice ->> 'id')::uuid AND ia.user_id = u.id))
           OR r.role_kind = 'ANY_USER')
    ORDER BY r.precedence, r.code;
$$;
