-- =====================================================================
-- Cargill LATAM Invoice Workflow - demo master data for Settings > Configuration
-- (countries, states, cities, business units, team codes, processes).
-- Re-runnable: rows that already exist (same code / name) are left alone, so it can be
-- applied to an existing database. Included by seed/seed.sql; can also be run on its own:
--   psql "<connection>" -f database/postgres/seed_master_data.sql
-- The core statuses are system data created by latam_v3/tables/app_statuses.sql.
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

INSERT INTO latam_v3.app_countries (code, name, sort_order)
SELECT v.code, v.name, v.ord
FROM (VALUES
    ('ARG', 'Argentina', 10), ('BRA', 'Brazil', 20), ('URU', 'Uruguay', 30),
    ('PAR', 'Paraguay', 40), ('CHL', 'Chile', 50), ('USA', 'United States', 60),
    -- SJO Invoice Processing (Central America)
    ('CRI', 'Costa Rica', 70), ('NIC', 'Nicaragua', 80), ('GTM', 'Guatemala', 90),
    ('HND', 'Honduras', 100), ('SLV', 'El Salvador', 110), ('PAN', 'Panama', 120)
) AS v (code, name, ord)
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_countries c WHERE lower(c.code) = lower(v.code) OR lower(c.name) = lower(v.name));

INSERT INTO latam_v3.app_states (country_id, code, name, sort_order)
SELECT c.id, v.code, v.name, v.ord
FROM (VALUES
    ('ARG', 'SF',  'Santa Fe',            10),
    ('ARG', 'BA',  'Buenos Aires',        20),
    ('ARG', 'CB',  'Córdoba',             30),
    ('BRA', 'SP',  'São Paulo',           10),
    ('BRA', 'PR',  'Paraná',              20),
    ('URU', 'CO',  'Colonia',             10),
    ('PAR', 'CE',  'Central',             10),
    ('CHL', 'VS',  'Valparaíso',          10),
    ('USA', 'MN',  'Minnesota',           10)
) AS v (country, code, name, ord)
JOIN latam_v3.app_countries c ON c.code = v.country
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_states s WHERE s.country_id = c.id AND lower(s.name) = lower(v.name));

INSERT INTO latam_v3.app_cities (state_id, name, sort_order)
SELECT s.id, v.name, v.ord
FROM (VALUES
    ('ARG', 'Santa Fe',     'Rosario',            10),
    ('ARG', 'Santa Fe',     'San Lorenzo',        20),
    ('ARG', 'Santa Fe',     'Puerto General San Martín', 30),
    ('ARG', 'Buenos Aires', 'Bahía Blanca',       10),
    ('ARG', 'Buenos Aires', 'Necochea',           20),
    ('ARG', 'Córdoba',      'Córdoba',            10),
    ('BRA', 'São Paulo',    'Santos',             10),
    ('BRA', 'Paraná',       'Paranaguá',          10),
    ('URU', 'Colonia',      'Nueva Palmira',      10),
    ('PAR', 'Central',      'Villeta',            10),
    ('CHL', 'Valparaíso',   'Valparaíso',         10),
    ('USA', 'Minnesota',    'Minneapolis',        10)
) AS v (country, state, name, ord)
JOIN latam_v3.app_countries c ON c.code = v.country
JOIN latam_v3.app_states s    ON s.country_id = c.id AND s.name = v.state
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_cities x WHERE x.state_id = s.id AND lower(x.name) = lower(v.name));

INSERT INTO latam_v3.app_business_units (code, name, description, sort_order)
SELECT v.code, v.name, v.description, v.ord
FROM (VALUES
    ('GP',     'General Payments',             'Global payment processing operations',      10),
    ('SJO',    'San José Operations',          'SJO invoice and index processing',          20),
    ('ROSPBU', 'Rosario Port Business Unit',   'Rosario port freight and invoice reporting', 30),
    ('GOSC',   'Grain & Oilseeds Supply Chain','Origination, freight and storage',          40),
    ('CFN',    'CFN',                          'Business unit used by SJO invoices',        50)
) AS v (code, name, description, ord)
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_business_units b WHERE lower(b.code) = lower(v.code) OR lower(b.name) = lower(v.name));

-- Teams (queues) already exist from seed/seed.sql / earlier data: give them codes and descriptions
UPDATE latam_v3.app_teams t
SET code = v.code, description = v.description, sort_order = v.ord, updated_at = now()
FROM (VALUES
    ('Reception Team',  'RCPT', 'Receives and registers incoming invoices', 10),
    ('Support Team',    'SUPP', 'Resolves invoice exceptions and vendor queries', 20),
    ('Finance Team',    'FIN',  'Approves invoices and releases payments', 30),
    ('Operations Team', 'OPS',  'Validates freight and operational data', 40)
) AS v (name, code, description, ord)
WHERE t.name = v.name AND t.code IS NULL;

INSERT INTO latam_v3.app_teams (code, name, description, sort_order)
SELECT v.code, v.name, v.description, v.ord
FROM (VALUES
    ('RCPT', 'Reception Team',  'Receives and registers incoming invoices',        10),
    ('SUPP', 'Support Team',    'Resolves invoice exceptions and vendor queries',  20),
    ('FIN',  'Finance Team',    'Approves invoices and releases payments',         30),
    ('OPS',  'Operations Team', 'Validates freight and operational data',          40)
) AS v (code, name, description, ord)
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_teams t WHERE lower(t.name) = lower(v.name));

INSERT INTO latam_v3.app_processes (code, name, description, sort_order)
SELECT v.code, v.name, v.description, v.ord
FROM (VALUES
    ('FREIGHT-INV', 'Freight Invoice Processing', 'Freight invoices from carriers (CTG / CCPP)', 10),
    ('INDEX-PROC',  'Index Processing',           'Index and catalog validation for SJO',        20),
    ('INV-REPORT',  'Invoice Reporting',          'ROSPBU invoice reports',                      30),
    ('PAYMENT',     'Payment Processing',         'Payment release and settlement',              40)
) AS v (code, name, description, ord)
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_processes p WHERE lower(p.code) = lower(v.code) OR lower(p.name) = lower(v.name));

-- First queue in the workflow (invoices arrive here from the scanning robot)
INSERT INTO latam_v3.app_teams (code, name, description, sort_order)
SELECT 'BOT', 'BOT Scanning', 'Invoices captured by the scanning robot, waiting for reception', 5
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_teams WHERE lower(name) = 'bot scanning');

INSERT INTO latam_v3.app_processes (code, name, description, sort_order)
SELECT 'JDE', 'JDE Process', 'Invoice posted through JD Edwards', 5
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_processes WHERE lower(code) = 'jde' OR lower(name) = 'jde process');

-- (The demo-invoice workflow fields that used to be filled here belonged to the legacy app.invoices table, which no longer exists in latam_v3.)

COMMIT;

-- ERP systems (SJO invoice "ERP" list) - runs after the COMMIT above, on its own
INSERT INTO latam_v3.sjo_erp_systems (code, name, description, sort_order)
SELECT v.code, v.name, v.description, v.ord
FROM (VALUES
    ('JDE', 'JD Edwards', 'Oracle JD Edwards EnterpriseOne', 10),
    ('SAP', 'SAP',        'SAP S/4HANA / ECC',               20)
) AS v (code, name, description, ord)
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.sjo_erp_systems e WHERE lower(e.code) = lower(v.code) OR lower(e.name) = lower(v.name));
