-- =====================================================================
-- app.field_access_rules - field access per application x screen x field x role x status
-- role_id / state_id NULL = any. Lookup (app.usp_field_access_get): the most specific row wins
-- (role + status, then role, then status, then neither); ties go to the role with the lowest precedence.
-- A field with no row is not governed here (the API treats it as READ_ONLY).
-- Depends on: app.applications, app.workflow_roles, app.workflow_states, app_auth.users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS app.field_access_rules (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_field_access_rules PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_field_access_rules_application REFERENCES app.applications (id),
    screen          varchar(50)     NOT NULL DEFAULT 'invoice_details',
    field_key       varchar(100)    NOT NULL,                   -- snake_case invoice field / element key
    role_id         uuid            NULL CONSTRAINT fk_field_access_rules_role  REFERENCES app.workflow_roles (id),
    state_id        uuid            NULL CONSTRAINT fk_field_access_rules_state REFERENCES app.workflow_states (id),
    access          varchar(10)     NOT NULL
                    CONSTRAINT ck_field_access_rules_access CHECK (access IN ('EDITABLE', 'READ_ONLY', 'HIDDEN')),
    source_ref      varchar(100)    NULL,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_field_access_rules_created_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_field_access_rules_updated_by REFERENCES app_auth.users (id) ON DELETE SET NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_field_access_rules ON app.field_access_rules (
    application_id, lower(screen), lower(field_key),
    coalesce(role_id,  '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(state_id, '00000000-0000-0000-0000-000000000000'::uuid));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
