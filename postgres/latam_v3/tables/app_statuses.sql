-- =====================================================================
-- latam_v3.app_statuses - Configuration > Statuses: the invoice workflow statuses.
-- Each app invoice table (latam_v3.gpp_invoices, latam_v3.sjo_invoices, latam_v3.rospbu_invoices) references
-- statuses.code with ON UPDATE CASCADE, so renaming a
-- code updates existing invoices and a status in use cannot be deleted.
-- The four core statuses are system data (inserted here, not in seed/seed.sql).
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_statuses (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_statuses PRIMARY KEY,
    code        varchar(60)     NOT NULL CONSTRAINT uq_statuses_code UNIQUE,  -- value stored in invoices.status
    name        varchar(150)    NOT NULL,                       -- label shown in the UI
    description varchar(500)    NULL,
    color       varchar(20)     NULL,                           -- pill style: warning | info | success | danger | neutral
    sort_order  integer         NOT NULL DEFAULT 0,
    is_active   boolean         NOT NULL DEFAULT true,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_statuses_name ON latam_v3.app_statuses (lower(name));

-- Core workflow statuses (required by existing invoices)
INSERT INTO latam_v3.app_statuses (code, name, description, color, sort_order) VALUES
    ('Pending',   'Pending',   'Received, waiting for review',  'warning', 10),
    ('Approved',  'Approved',  'Reviewed and approved',         'success', 20),
    ('Processed', 'Processed', 'Posted for payment',            'info',    30),
    ('Rejected',  'Rejected',  'Rejected during review',        'danger',  40)
ON CONFLICT (code) DO NOTHING;

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
