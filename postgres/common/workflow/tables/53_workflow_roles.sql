-- =====================================================================
-- latam_v3.app_workflow_roles - who can act on an invoice, per application
--   TEAM       member of team_id (latam_v3.app_team_members, any module of the application)
--   ASSIGNEE   the invoice's assignee for this role: assignee_source ASSIGNED_USER = invoices.assigned_user_id,
--              INVOICE_ASSIGNEE = latam_v3.app_invoice_assignees (Coding User, Approval User, Usuario de la BU)
--   SUPER_USER member of team_id; inherits_owner_team_rules = acts as the invoice's owning team (GP)
--   ANY_USER   every signed-in user (fallback lists)
--   SYSTEM     file uploads / background jobs; never offered to users
-- precedence: the user's roles are tried in ascending order; the first role with matching transitions wins.
-- Depends on: latam_v3.app_applications, latam_v3.app_teams, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_roles (
    id                          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_roles PRIMARY KEY,
    application_id              uuid            NOT NULL CONSTRAINT fk_workflow_roles_application REFERENCES latam_v3.app_applications (id),
    code                        varchar(40)     NOT NULL,
    name                        varchar(150)    NOT NULL,
    role_kind                   varchar(20)     NOT NULL
                                CONSTRAINT ck_workflow_roles_kind CHECK (role_kind IN ('TEAM', 'ASSIGNEE', 'SUPER_USER', 'ANY_USER', 'SYSTEM')),
    team_id                     uuid            NULL CONSTRAINT fk_workflow_roles_team REFERENCES latam_v3.app_teams (id),
    assignee_source             varchar(20)     NULL
                                CONSTRAINT ck_workflow_roles_assignee_source CHECK (assignee_source IN ('ASSIGNED_USER', 'INVOICE_ASSIGNEE')),
    precedence                  integer         NOT NULL DEFAULT 100,
    inherits_owner_team_rules   boolean         NOT NULL DEFAULT false,
    is_active                   boolean         NOT NULL DEFAULT true,
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    created_by                  uuid            NULL CONSTRAINT fk_workflow_roles_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by                  uuid            NULL CONSTRAINT fk_workflow_roles_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    CONSTRAINT ck_workflow_roles_team CHECK ((role_kind IN ('TEAM', 'SUPER_USER')) = (team_id IS NOT NULL)),
    CONSTRAINT ck_workflow_roles_assignee CHECK ((role_kind = 'ASSIGNEE') = (assignee_source IS NOT NULL))
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_workflow_roles_code ON latam_v3.app_workflow_roles (application_id, lower(code));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
