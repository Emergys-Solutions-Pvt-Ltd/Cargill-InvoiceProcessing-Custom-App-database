-- =====================================================================
-- latam_v3.app_cities - Configuration > Cities, each belonging to a state
-- Depends on: latam_v3.app_states
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_cities (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_cities PRIMARY KEY,
    state_id    uuid         NOT NULL CONSTRAINT fk_cities_state REFERENCES latam_v3.app_states (id),
    code        varchar(30)     NULL,
    name        varchar(150)    NOT NULL,
    description varchar(500)    NULL,
    sort_order  integer         NOT NULL DEFAULT 0,
    is_active   boolean         NOT NULL DEFAULT true,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_cities_name ON latam_v3.app_cities (state_id, lower(name));
CREATE INDEX IF NOT EXISTS ix_cities_state ON latam_v3.app_cities (state_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
