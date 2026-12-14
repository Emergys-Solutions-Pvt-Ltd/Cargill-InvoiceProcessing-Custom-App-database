-- =====================================================================
-- latam_v3.app_vendors - invoice vendors, unique by CUIT (Argentine tax id)
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_vendors (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_vendors PRIMARY KEY,
    legal_name  varchar(255)    NOT NULL,
    cuit        varchar(20)     NOT NULL CONSTRAINT uq_vendors_cuit UNIQUE,   -- e.g. 30-50001234-9
    is_active   boolean         NOT NULL DEFAULT true,
    created_at  timestamptz(0)  NOT NULL DEFAULT now()
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
