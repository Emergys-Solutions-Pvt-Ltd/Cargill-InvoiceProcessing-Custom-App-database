-- =====================================================================
-- latam.app_master_data_entities - registry of the Configuration (master data) entities.
-- app.usp_master_data_* build their SQL from this table, so it doubles as the
-- whitelist of tables those functions may touch. System data: kept in sync here.
-- Depends on: the master data tables (05, 14-19)
-- Idempotent. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam.app_master_data_entities (
    entity          varchar(40)     NOT NULL CONSTRAINT pk_master_data_entities PRIMARY KEY,  -- API name, e.g. business-units
    table_name      varchar(63)     NOT NULL CONSTRAINT uq_master_data_entities_table UNIQUE,
    label           varchar(60)     NOT NULL,                   -- singular, used in messages
    parent_entity   varchar(40)     NULL CONSTRAINT fk_master_data_entities_parent REFERENCES latam.app_master_data_entities (entity),
    parent_column   varchar(63)     NULL,
    code_required   boolean         NOT NULL DEFAULT false,
    has_color       boolean         NOT NULL DEFAULT false,
    sort_order      integer         NOT NULL DEFAULT 0,
    CONSTRAINT ck_master_data_entities_parent CHECK ((parent_entity IS NULL) = (parent_column IS NULL))
);

INSERT INTO latam.app_master_data_entities
    (entity, table_name, label, parent_entity, parent_column, code_required, has_color, sort_order)
VALUES
    ('countries',      'app_countries',      'Country',       NULL,        NULL,         true,  false, 10),
    ('states',         'app_states',         'State',         'countries', 'country_id', false, false, 20),
    ('cities',         'app_cities',         'City',          'states',    'state_id',   false, false, 30),
    ('business-units', 'app_business_units', 'Business unit', NULL,        NULL,         true,  false, 40),
    ('teams',          'app_teams',          'Team',          NULL,        NULL,         false, false, 50),
    ('statuses',       'app_statuses',       'Status',        NULL,        NULL,         true,  true,  60),
    ('processes',      'app_processes',      'Process',       NULL,        NULL,         true,  false, 70)
ON CONFLICT (entity) DO UPDATE
    SET table_name    = EXCLUDED.table_name,
        label         = EXCLUDED.label,
        parent_entity = EXCLUDED.parent_entity,
        parent_column = EXCLUDED.parent_column,
        code_required = EXCLUDED.code_required,
        has_color     = EXCLUDED.has_color,
        sort_order    = EXCLUDED.sort_order;

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
-- Schema of the list's table: always latam now (the column stays: the generic master-data procedures read schema + table from here)
ALTER TABLE latam.app_master_data_entities ADD COLUMN IF NOT EXISTS schema_name varchar(63) NOT NULL DEFAULT 'latam';
-- Rows that still carry the old schema name (database renamed from latam_v3 on 2026-12-18): the generic procedures build %I.%I from schema_name
UPDATE latam.app_master_data_entities SET schema_name = 'latam' WHERE schema_name = 'latam_v3';
-- The column default of a database renamed from latam_v3 still says 'latam_v3' (ADD COLUMN IF NOT EXISTS above does not change an existing column): set it.
ALTER TABLE latam.app_master_data_entities ALTER COLUMN schema_name SET DEFAULT 'latam';
