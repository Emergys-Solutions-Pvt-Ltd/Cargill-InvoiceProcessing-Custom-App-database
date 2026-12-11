-- =====================================================================
-- app.application_processes - which global processes (app.processes) an application uses.
-- GP: processes (SOE, Central Elevator, JDE, PO Entry, Glucovil, Provimi).
-- SJO / ROSPBU: invoice types (PO, Direct Voucher, Financial Order), read from invoices.process_id.
-- Depends on: app.applications, app.processes, app_auth.users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS app.application_processes (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_application_processes PRIMARY KEY,
    application_id  uuid            NOT NULL CONSTRAINT fk_application_processes_application REFERENCES app.applications (id),
    process_id      uuid            NOT NULL CONSTRAINT fk_application_processes_process REFERENCES app.processes (id),
    sort_order      integer         NOT NULL DEFAULT 0,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    created_by      uuid            NULL CONSTRAINT fk_application_processes_created_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    updated_by      uuid            NULL CONSTRAINT fk_application_processes_updated_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    CONSTRAINT uq_application_processes UNIQUE (application_id, process_id)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
