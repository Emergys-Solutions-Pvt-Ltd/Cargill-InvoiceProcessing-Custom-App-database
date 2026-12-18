-- =====================================================================
-- latam_v3.app_country_stations - "Country Station" values such as "ARG - Rosario Port"
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_country_stations (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_country_stations PRIMARY KEY,
    country_code    char(3)         NOT NULL,
    station_name    varchar(150)    NOT NULL,
    display_name    varchar(160)    GENERATED ALWAYS AS (country_code || ' - ' || station_name) STORED,
    CONSTRAINT uq_country_stations UNIQUE (country_code, station_name)
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
