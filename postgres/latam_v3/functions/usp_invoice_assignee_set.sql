-- =====================================================================
-- latam_v3.usp_invoice_assignee_set - set or clear the invoice's user for an ASSIGNEE role
-- (Coding User, Approval User, Usuario de la BU; GP assign-to writes invoices.assigned_user_id)
-- Request:  p_app, p_invoice_id, p_role_code, p_assignee_user_id (NULL = clear), p_user_id (actor)
-- Response: latam_v3.udt_row_count_result
-- Errors:   CA400 not an ASSIGNEE role of the application, or the actor may not assign on this invoice;
--           CA404 application / invoice / user not found
-- Who may assign (H-OR-DB-001, B2 REQUEST 2): an active Admin (latam_v3.app_auth_users.role), or a user who holds a workflow role
-- other than ANY_USER that has at least one current option on the invoice (latam_v3.ufn_workflow_options), i.e. the user
-- the invoice is with right now. ANY_USER is excluded so a catch-all rule (ROSPBU "any user -> Indexing") gives no
-- assign right. No actor (p_user_id NULL) = refused. The engine re-checks assignees on moves.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_invoice_assignee_set(p_app text, p_invoice_id uuid, p_role_code text,
                                                        p_assignee_user_id uuid, p_user_id uuid)
RETURNS latam_v3.udt_row_count_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app       latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_role      latam_v3.app_workflow_roles;
    v_invoice   jsonb;
BEGIN
    PERFORM set_config('app.user_id', coalesce(p_user_id::text, ''), true);
    v_invoice := latam_v3.ufn_workflow_invoice_get(v_app, p_invoice_id, true);
    SELECT * INTO v_role FROM latam_v3.app_workflow_roles
    WHERE application_id = v_app.id AND lower(code) = lower(btrim(p_role_code)) AND role_kind = 'ASSIGNEE' AND is_active;
    IF v_role.id IS NULL THEN
        RAISE EXCEPTION 'Unknown assignee role ''%''.', coalesce(p_role_code, '') USING ERRCODE = 'CA400';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE id = p_user_id AND status = 'Active' AND role = 'Admin')
       AND NOT EXISTS (SELECT 1
                       FROM latam_v3.ufn_workflow_options(v_app.id, v_invoice, p_user_id) o
                       JOIN latam_v3.app_workflow_roles ar ON ar.application_id = v_app.id AND ar.code = o.acting_role_code
                       WHERE ar.role_kind <> 'ANY_USER') THEN
        RAISE EXCEPTION 'You cannot assign users on this invoice: it is not with you.' USING ERRCODE = 'CA400';
    END IF;
    IF p_assignee_user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users WHERE id = p_assignee_user_id AND status = 'Active') THEN
        RAISE EXCEPTION 'User not found.' USING ERRCODE = 'CA404';
    END IF;

    IF v_role.assignee_source = 'ASSIGNED_USER' THEN
        EXECUTE format('UPDATE latam_v3.%I SET assigned_user_id = $1, updated_by = $2, updated_at = now(), row_version = row_version + 1 WHERE id = $3',
                       v_app.db_schema || '_invoices')
            USING p_assignee_user_id, p_user_id, p_invoice_id;
    ELSIF p_assignee_user_id IS NULL THEN
        DELETE FROM latam_v3.app_invoice_assignees WHERE application_id = v_app.id AND invoice_id = p_invoice_id AND role_id = v_role.id;
    ELSE
        INSERT INTO latam_v3.app_invoice_assignees (application_id, invoice_id, role_id, user_id, created_by, updated_by)
        VALUES (v_app.id, p_invoice_id, v_role.id, p_assignee_user_id, p_user_id, p_user_id)
        ON CONFLICT (application_id, invoice_id, role_id)
        DO UPDATE SET user_id = EXCLUDED.user_id, updated_by = EXCLUDED.updated_by, updated_at = now();
    END IF;
    RETURN ROW(1)::latam_v3.udt_row_count_result;
END;
$$;
