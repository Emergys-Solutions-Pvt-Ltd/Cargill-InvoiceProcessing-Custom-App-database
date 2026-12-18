-- =====================================================================
-- latam_v3.app_field_access_rules - field access per application x screen x field x role x status (+ condition)
-- role_id / state_id NULL = any. access: EDITABLE, READ_ONLY, HIDDEN, REQUIRED (= editable and must be filled).
-- condition (jsonb, NULL = always) is evaluated against the invoice; all keys must hold (AND):
--   {"process":    ["JDE", "PO-ENTRY"],          -- invoice process code or name (latam_v3.app_processes)
--    "status":     ["Rejected", "Pending"],      -- invoice status code
--    "ownerTeam":  ["GP Payer Team"],            -- name of the owning team (invoice team_id)
--    "fieldSet":   "credit_note" | [..],         -- column(s) not null / not '' / not false
--    "fieldEmpty": "nro_de_o6"   | [..],         -- column(s) null / '' / false
--    "fieldIn":    {"currency_code": ["USD", "EUR"]},
--    "not":        { <condition> }}              -- negation of a nested condition
-- Text compares are case-insensitive. Checked by latam_v3.ufn_field_access_condition_check, evaluated by
-- latam_v3.ufn_field_access_condition_match.
-- Lookup (latam_v3.usp_field_access_get): the most specific row wins (role + status, then role, then status,
-- then neither; within each, a rule with more condition keys first); ties go to the lower role precedence.
-- source: page_logic | layout | admin; source_ref = BRD rule id; source_note = Salesforce condition text;
-- is_provisional = taken from Salesforce code, not yet confirmed by Cargill.
-- A field with no row is not governed here (the API treats it as READ_ONLY).
-- Depends on: latam_v3.app_applications, latam_v3.app_workflow_roles, latam_v3.app_workflow_states, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_field_access_rules (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_field_access_rules PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_field_access_rules_application REFERENCES latam_v3.app_applications (id),
    screen          varchar(50)     NOT NULL DEFAULT 'invoice_details',
    field_key       varchar(100)    NOT NULL,                   -- snake_case invoice field / element key
    role_id         uuid            NULL CONSTRAINT fk_field_access_rules_role  REFERENCES latam_v3.app_workflow_roles (id),
    state_id        uuid            NULL CONSTRAINT fk_field_access_rules_state REFERENCES latam_v3.app_workflow_states (id),
    access          varchar(10)     NOT NULL
                    CONSTRAINT ck_field_access_rules_access CHECK (access IN ('EDITABLE', 'READ_ONLY', 'HIDDEN')),
    source_ref      varchar(100)    NULL,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_field_access_rules_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_field_access_rules_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_field_access_rules ON latam_v3.app_field_access_rules (
    application_id, lower(screen), lower(field_key),
    coalesce(role_id,  '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(state_id, '00000000-0000-0000-0000-000000000000'::uuid));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----

-- 2026-12-14 (H-OR-DB-004): REQUIRED access, condition, source, source_note, is_provisional;
-- unique key now includes the condition (two rules may differ by condition only).
ALTER TABLE latam_v3.app_field_access_rules ADD COLUMN IF NOT EXISTS condition      jsonb          NULL;
ALTER TABLE latam_v3.app_field_access_rules ADD COLUMN IF NOT EXISTS source         varchar(20)    NOT NULL DEFAULT 'admin';
ALTER TABLE latam_v3.app_field_access_rules ADD COLUMN IF NOT EXISTS source_note    varchar(1000)  NULL;
ALTER TABLE latam_v3.app_field_access_rules ADD COLUMN IF NOT EXISTS is_provisional boolean        NOT NULL DEFAULT false;

DO $$
BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE connamespace = 'latam_v3'::regnamespace AND conname = 'ck_field_access_rules_access'
                   AND pg_get_constraintdef(oid) LIKE '%REQUIRED%') THEN
        ALTER TABLE latam_v3.app_field_access_rules DROP CONSTRAINT IF EXISTS ck_field_access_rules_access;
        ALTER TABLE latam_v3.app_field_access_rules ADD CONSTRAINT ck_field_access_rules_access
            CHECK (access IN ('EDITABLE', 'READ_ONLY', 'HIDDEN', 'REQUIRED'));
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE connamespace = 'latam_v3'::regnamespace AND conname = 'ck_field_access_rules_source') THEN
        ALTER TABLE latam_v3.app_field_access_rules ADD CONSTRAINT ck_field_access_rules_source
            CHECK (source IN ('page_logic', 'layout', 'admin'));
    END IF;
    IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE connamespace = 'latam_v3'::regnamespace AND conname = 'ck_field_access_rules_condition') THEN
        ALTER TABLE latam_v3.app_field_access_rules ADD CONSTRAINT ck_field_access_rules_condition
            CHECK (condition IS NULL OR jsonb_typeof(condition) = 'object');
    END IF;
    IF EXISTS (SELECT 1 FROM pg_indexes WHERE schemaname = 'latam_v3' AND indexname = 'uq_field_access_rules'
               AND indexdef NOT LIKE '%condition%') THEN
        DROP INDEX latam_v3.uq_field_access_rules;
    END IF;
END $$;

CREATE UNIQUE INDEX IF NOT EXISTS uq_field_access_rules ON latam_v3.app_field_access_rules (
    application_id, lower(screen), lower(field_key),
    coalesce(role_id,  '00000000-0000-0000-0000-000000000000'::uuid),
    coalesce(state_id, '00000000-0000-0000-0000-000000000000'::uuid),
    md5(coalesce(condition::text, '')));
