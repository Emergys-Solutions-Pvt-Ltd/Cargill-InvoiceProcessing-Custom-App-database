-- =====================================================================
-- latam_v3.app_processes - Configuration > Processes (business processes handled by the apps)
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_processes (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_processes PRIMARY KEY,
    code        varchar(30)     NOT NULL,                       -- e.g. FREIGHT-INV
    name        varchar(150)    NOT NULL,
    description varchar(500)    NULL,
    sort_order  integer         NOT NULL DEFAULT 0,
    is_active   boolean         NOT NULL DEFAULT true,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_processes_code ON latam_v3.app_processes (lower(code));
CREATE UNIQUE INDEX IF NOT EXISTS uq_processes_name ON latam_v3.app_processes (lower(name));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
