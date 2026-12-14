-- =====================================================================
-- latam_v3.app_states - Configuration > States / provinces, each belonging to a country
-- Depends on: latam_v3.app_countries
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_states (
    id          uuid DEFAULT gen_random_uuid() CONSTRAINT pk_states PRIMARY KEY,
    country_id  uuid         NOT NULL CONSTRAINT fk_states_country REFERENCES latam_v3.app_countries (id),
    code        varchar(30)     NULL,                           -- e.g. SF (Santa Fe)
    name        varchar(150)    NOT NULL,
    description varchar(500)    NULL,
    sort_order  integer         NOT NULL DEFAULT 0,
    is_active   boolean         NOT NULL DEFAULT true,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at  timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_states_name ON latam_v3.app_states (country_id, lower(name));
CREATE UNIQUE INDEX IF NOT EXISTS uq_states_code ON latam_v3.app_states (country_id, lower(code)) WHERE code IS NOT NULL;
CREATE INDEX IF NOT EXISTS ix_states_country ON latam_v3.app_states (country_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
