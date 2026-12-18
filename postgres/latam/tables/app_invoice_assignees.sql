-- =====================================================================
-- latam.app_invoice_assignees - per-invoice assignee for an ASSIGNEE role with assignee_source INVOICE_ASSIGNEE
-- (Coding User, Approval User, Usuario de la BU). invoice_id points at <db_schema>.<db_schema>_invoices.id
-- of the application (no FK: three invoice tables). GP "assign to" stays in invoices.assigned_user_id.
-- Depends on: latam.app_applications, latam.app_workflow_roles, latam.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.app_invoice_assignees (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_invoice_assignees PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_invoice_assignees_application REFERENCES latam.app_applications (id),
    invoice_id      uuid            NOT NULL,
    role_id         uuid            NOT NULL CONSTRAINT fk_invoice_assignees_role REFERENCES latam.app_workflow_roles (id),
    user_id         uuid            NOT NULL CONSTRAINT fk_invoice_assignees_user REFERENCES latam.app_auth_users (id),
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_invoice_assignees_created_by REFERENCES latam.app_auth_users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_invoice_assignees_updated_by REFERENCES latam.app_auth_users (id) ON DELETE SET NULL,
    CONSTRAINT uq_invoice_assignees UNIQUE (application_id, invoice_id, role_id)
);

CREATE INDEX IF NOT EXISTS ix_invoice_assignees_user ON latam.app_invoice_assignees (user_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
