-- latam: HAND-WRITTEN
-- =====================================================================
-- latam dummy invoices (LOCAL only; user decision 2026-12-22, H-OR-DB-013 answer 6).
-- Salesforce-shaped rows (Excel column names, text values, Salesforce-style 18-character Ids starting 'DMY') loaded straight into the
-- sheet tables, as the data team will load real data; the companion rows come from the fill trigger. For every app, one invoice per (owner team, process) that
-- has an outgoing transition from each active status (at least 3 per status), so lists, details, field access and every transition can be tested. Plus vendors (CUIT rows: GP ros_cuit, SJO sjo_cuit, ROSPBU rospbu_cuit) and coding lines, and GP CCPP lines.
-- Values only follow the pattern of the Excel samples: no real Salesforce ids, names or e-mails.
-- Re-runnable: deletes the earlier dummy rows (Id LIKE 'DMY%') first.
--   psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/latam/seed/dummy_invoices.sql
-- =====================================================================
\set ON_ERROR_STOP on
BEGIN;

DELETE FROM latam.gp_ccpp WHERE id LIKE 'DMY%';
DELETE FROM latam.sjo_code_table WHERE id LIKE 'DMY%';
DELETE FROM latam.rospbu_code_table WHERE id LIKE 'DMY%';
DELETE FROM latam.gp_invoice WHERE id LIKE 'DMY%';
DELETE FROM latam.sjo_invoice WHERE id LIKE 'DMY%';
DELETE FROM latam.rospbu_invoice WHERE id LIKE 'DMY%';
DELETE FROM latam.sjo_cuit WHERE id LIKE 'DMY%';
DELETE FROM latam.rospbu_cuit WHERE id LIKE 'DMY%';
DELETE FROM latam.ros_cuit WHERE id LIKE 'DMY%';

-- ---- helpers for this script only
CREATE TEMP TABLE dmy_state ON COMMIT DROP AS
SELECT ap.db_schema AS app, s.status_code, s.default_owner_team_id AS team_id, t.name AS team_name,
       row_number() OVER (PARTITION BY ap.db_schema ORDER BY s.sort_order, s.status_code) AS state_no
FROM latam.app_workflow_states s
JOIN latam.app_applications ap ON ap.id = s.application_id
LEFT JOIN latam.app_teams t ON t.id = s.default_owner_team_id
WHERE s.kind = 'STATUS' AND s.is_active AND ap.db_schema IN ('gpp', 'sjo', 'rospbu');

CREATE TEMP TABLE dmy_proc ON COMMIT DROP AS
SELECT ap.db_schema AS app, p.code, row_number() OVER (PARTITION BY ap.db_schema ORDER BY p.code) AS proc_no,
       count(*) OVER (PARTITION BY ap.db_schema) AS proc_count
FROM latam.app_application_processes x
JOIN latam.app_applications ap ON ap.id = x.application_id
JOIN latam.app_processes p ON p.id = x.process_id
WHERE ap.db_schema IN ('gpp', 'sjo', 'rospbu');

-- One invoice per (owner team, process) that has an outgoing transition from the status (so every transition can be tried),
-- at least 3 per status (repeated, else the status's default team); GP stage = the stage the transitions into the status set.
CREATE TEMP TABLE dmy_combo ON COMMIT DROP AS
SELECT DISTINCT ap.db_schema AS app, fs.status_code, coalesce(t.owner_team_id, r.team_id) AS team_id, pr.code AS process_code,
       (t.from_state_id IS NULL) AS from_any
FROM latam.app_workflow_transitions t
JOIN latam.app_applications ap ON ap.id = t.application_id
JOIN latam.app_workflow_states fs ON fs.application_id = t.application_id AND fs.kind = 'STATUS' AND fs.is_active
                                       AND (fs.id = t.from_state_id OR t.from_state_id IS NULL)   -- NULL from-state = from any status
LEFT JOIN latam.app_workflow_roles r ON r.id = t.actor_role_id
LEFT JOIN latam.app_processes pr ON pr.id = t.process_id
WHERE t.is_active AND ap.db_schema IN ('gpp', 'sjo', 'rospbu') AND coalesce(t.owner_team_id, r.team_id) IS NOT NULL;

CREATE TEMP TABLE dmy_inv ON COMMIT DROP AS
WITH c0 AS (
    SELECT st.app, st.status_code, st.state_no, coalesce(c.team_id, st.team_id) AS team_id, c.process_code,
           row_number() OVER (PARTITION BY st.app, st.status_code ORDER BY c.from_any, c.team_id, c.process_code) AS k,
           count(*) OVER (PARTITION BY st.app, st.status_code) AS kc
    FROM dmy_state st
    LEFT JOIN dmy_combo c ON c.app = st.app AND c.status_code = st.status_code
), c AS (SELECT * FROM c0 WHERE k <= 4)   -- at most 4 (team, process) pairs per status, status-specific transitions first
SELECT c.app, c.status_code, c.team_id, t.name AS team_name, c.process_code, c.state_no, n.n,
       (SELECT ts.status_code FROM latam.app_workflow_transitions x
        JOIN latam.app_applications ap ON ap.id = x.application_id AND ap.db_schema = c.app
        JOIN latam.app_workflow_states tos ON tos.id = x.to_state_id AND tos.status_code = c.status_code
        JOIN latam.app_workflow_states ts ON ts.id = x.to_stage_id
        GROUP BY ts.status_code ORDER BY count(*) DESC, ts.status_code LIMIT 1) AS stage,
       row_number() OVER (PARTITION BY c.app ORDER BY c.state_no, c.k, n.n) AS seq
FROM c
CROSS JOIN LATERAL generate_series(1, greatest(1, ceil(3.0 / least(c.kc, 4))::int)) AS n(n)
LEFT JOIN latam.app_teams t ON t.id = c.team_id;

CREATE TEMP TABLE dmy_station ON COMMIT DROP AS
SELECT station_name, row_number() OVER (ORDER BY country_code, station_name) AS no, count(*) OVER () AS cnt FROM latam.app_country_stations;

-- Salesforce-style ids and dates
-- typed sheet columns (H-OR-DB-018): the rows below are written as Salesforce-style text into a text-only staging copy of each sheet table
-- (tx_<table>), then pg_temp.load() moves them into latam, casting each value to its column type (blank -> NULL), as a data load would.
CREATE FUNCTION pg_temp.stage(p_table text) RETURNS void LANGUAGE plpgsql AS $f$
BEGIN
    EXECUTE (SELECT format('CREATE TEMP TABLE %I ON COMMIT DROP AS SELECT %s WHERE false', 'tx_' || p_table,
                           string_agg(format('NULL::text AS %I', a.attname), ', ' ORDER BY a.attnum))
             FROM pg_attribute a WHERE a.attrelid = ('latam.' || p_table)::regclass AND a.attnum > 0 AND NOT a.attisdropped);
END $f$;
CREATE FUNCTION pg_temp.load(p_table text) RETURNS bigint LANGUAGE plpgsql AS $f$
DECLARE v_n bigint;
BEGIN
    EXECUTE (SELECT format('INSERT INTO latam.%I (%s) SELECT %s FROM %I', p_table,
                           string_agg(format('%I', a.attname), ', ' ORDER BY a.attnum),
                           string_agg(format('nullif(%I, '''')::%s', a.attname, format_type(a.atttypid, a.atttypmod)), ', ' ORDER BY a.attnum), 'tx_' || p_table)
             FROM pg_attribute a WHERE a.attrelid = ('latam.' || p_table)::regclass AND a.attnum > 0 AND NOT a.attisdropped);
    GET DIAGNOSTICS v_n = ROW_COUNT;
    EXECUTE format('TRUNCATE %I', 'tx_' || p_table);
    RETURN v_n;
END $f$;
SELECT pg_temp.stage('ros_cuit');
SELECT pg_temp.stage('sjo_cuit');
SELECT pg_temp.stage('rospbu_cuit');
SELECT pg_temp.stage('gp_invoice');
SELECT pg_temp.stage('sjo_invoice');
SELECT pg_temp.stage('rospbu_invoice');
SELECT pg_temp.stage('sjo_code_table');
SELECT pg_temp.stage('rospbu_code_table');
SELECT pg_temp.stage('gp_ccpp');
CREATE FUNCTION pg_temp.sfid(p_kind text, p_app text, p_seq bigint) RETURNS text LANGUAGE sql IMMUTABLE AS
$$ SELECT 'DMY' || upper(left(p_kind, 2)) || upper(left(p_app, 3)) || lpad(p_seq::text, 10, '0') $$;
CREATE FUNCTION pg_temp.sfts(p_days int) RETURNS text LANGUAGE sql STABLE AS
$$ SELECT to_char((date_trunc('day', now()) - make_interval(days => p_days) + interval '10 hours') AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"') $$;
CREATE FUNCTION pg_temp.sfdate(p_days int) RETURNS text LANGUAGE sql STABLE AS
$$ SELECT to_char(current_date - p_days, 'YYYY-MM-DD') $$;

-- ---- vendors (CUIT rows): 6 each. GP invoices point to ros_cuit (lookup bmcrf_cuit__c, user decision 2026-12-22, H-OR-DB-015)
INSERT INTO tx_ros_cuit (id, name, isdeleted, createddate, lastmodifieddate, bmcrf_cuit__c, bmcrf_vendor_name__c, bmcrf_payement_term__c, bmcrf_ab_number__c)
SELECT pg_temp.sfid('cuit', 'gpp', g), format('30-%s-%s', lpad((71000000 + g)::text, 8, '0'), g % 10), 'false', pg_temp.sfts(400), pg_temp.sfts(30),
       format('30-%s-%s', lpad((71000000 + g)::text, 8, '0'), g % 10), format('Proveedor Demo GP %s S.A.', g), '30', (700000 + g)::text
FROM generate_series(1, 6) g;
SELECT pg_temp.load('ros_cuit');

INSERT INTO tx_sjo_cuit (id, name, isdeleted, createddate, lastmodifieddate, sjo_vendor_name__c, sjo_ab_number__c, sjo_ab_name__c, sjo_pais__c, sjo_bu__c,
                                  sjo_payment_term__c, sjo_inst_de_pago__c, sjo_urgente__c)
SELECT pg_temp.sfid('cuit', 'sjo', g), format('20-%s-%s', lpad((70000000 + g)::text, 8, '0'), g % 10), 'false', pg_temp.sfts(400), pg_temp.sfts(30),
       format('Proveedor Demo SJO %s S.A.', g), (500000 + g)::text, format('AB Demo %s', g),
       (SELECT c.name FROM latam.app_countries c ORDER BY c.sort_order, c.name LIMIT 1),
       (SELECT b.name FROM latam.app_business_units b ORDER BY b.sort_order, b.name LIMIT 1),
       '30', 'Transferencia', CASE WHEN g = 1 THEN 'true' ELSE 'false' END
FROM generate_series(1, 6) g;
SELECT pg_temp.load('sjo_cuit');

INSERT INTO tx_rospbu_cuit (id, name, isdeleted, createddate, lastmodifieddate, rospbu_vendor_name__c, rospbu_ab_number__c, rospbu_ab_name__c, rospbu_pais__c,
                                     rospbu_bu__c, rospbu_payment_term__c, rospbu_inst_de_pago__c, rospbu_urgente__c)
SELECT pg_temp.sfid('cuit', 'rospbu', g), format('80-%s-%s', lpad((80000000 + g)::text, 8, '0'), g % 10), 'false', pg_temp.sfts(400), pg_temp.sfts(30),
       format('Proveedor Demo ROSPBU %s S.R.L.', g), (600000 + g)::text, format('AB Demo %s', g),
       (SELECT c.name FROM latam.app_countries c ORDER BY c.sort_order, c.name LIMIT 1),
       (SELECT b.name FROM latam.app_business_units b ORDER BY b.sort_order, b.name LIMIT 1),
       '30', 'Transferencia', CASE WHEN g = 1 THEN 'true' ELSE 'false' END
FROM generate_series(1, 6) g;
SELECT pg_temp.load('rospbu_cuit');

-- ---- GP invoices
INSERT INTO tx_gp_invoice (id, name, isdeleted, createddate, lastmodifieddate, bmcrf_status__c, bmcrf_change_process__c, bmcrf_subprocess__c,
    bmcrf_invoice_id__c, bmcrf_1_invoice_number__c, bmcrf_2_invoice_number__c, bmcrf_invoice_date__c, bmcrf_invoice_total__c, bmcrf_invoice_currency__c,
    bmcrf_invoice_type__c, bmcrf_reception_date_time__c, bmcrf_email_reception_date__c, bmcrf_cuit__c, bmcrf_vendor_name__c, bmcrf_cuit_formula__c, bmcrf_country_station__c,
    bmcrf_origin__c, bmcrf_destination__c, bmcrf_claim_number__c, bmcrf_credit_note__c, bmcrf_high_priority__c, bmcrf_have_po__c, bmcrf_po_number__c,
    bmcrf_jde_number__c, bmcrf_observation__c, bmcrf_ismanual__c, bmcrf_clientemail__c, bmcrf_gp_stage__c)
SELECT pg_temp.sfid('inv', 'gpp', i.seq), format('DMY-GP-%s', lpad(i.seq::text, 4, '0')), 'false', pg_temp.sfts(60 - i.state_no::int), pg_temp.sfts(i.n),
       i.status_code, p.code, 'Fletes', format('DMY-GP-%s', lpad(i.seq::text, 4, '0')), lpad((i.seq % 99999)::text, 5, '0'), lpad((10000000 + i.seq)::text, 8, '0'),
       pg_temp.sfdate(40 + i.n::int), (1000 * i.seq + 250.75)::text, 'ARS', 'Factura A', pg_temp.sfts(35), pg_temp.sfts(35),
       pg_temp.sfid('cuit', 'gpp', 1 + i.seq % 6), format('Proveedor Demo GP %s S.A.', 1 + i.seq % 6),
       format('30-%s-%s', lpad((71000000 + 1 + i.seq % 6)::text, 8, '0'), (1 + i.seq % 6) % 10),
       (SELECT s.station_name FROM dmy_station s WHERE s.no = 1 + i.seq % s.cnt),
       'Buenos Aires', 'Santa Fe', '0', CASE WHEN i.n = 3 THEN 'true' ELSE 'false' END, CASE WHEN i.n = 1 THEN 'true' ELSE 'false' END,
       CASE WHEN p.code ILIKE 'PO%' THEN 'true' ELSE 'false' END, CASE WHEN p.code ILIKE 'PO%' THEN format('45%s', lpad(i.seq::text, 8, '0')) END,
       CASE WHEN p.code ILIKE 'JDE%' THEN format('J%s', lpad(i.seq::text, 7, '0')) END, 'Dummy invoice for latam testing', 'false',
       format('proveedor%s@example.com', 1 + i.seq % 6), i.stage
FROM dmy_inv i
LEFT JOIN dmy_proc p0 ON p0.app = i.app AND p0.proc_no = 1 + (i.seq % p0.proc_count)
CROSS JOIN LATERAL (SELECT coalesce(i.process_code, p0.code) AS code) p
WHERE i.app = 'gpp';
SELECT pg_temp.load('gp_invoice');

-- ---- SJO invoices
INSERT INTO tx_sjo_invoice (id, name, isdeleted, createddate, lastmodifieddate, sjo_estado__c, sjo_subproceso__c, sjo_team__c, sjo_source__c,
    sjo_id_fiscal__c, sjo_n_de_factura__c, sjo_fecha_de_la_factura__c, sjo_fecha_de_recibido__c, sjo_total_de_la_factura__c, sjo_subtotal__c,
    sjo_moneda_de_la_factura__c, sjo_tipo_de_documento__c, sjo_expiry_days__c, sjo_pais__c, sjo_bu__c, sjo_erp__c, sjo_po_number__c)
SELECT pg_temp.sfid('inv', 'sjo', i.seq), format('DMY-SJO-%s', lpad(i.seq::text, 4, '0')), 'false', pg_temp.sfts(60 - i.state_no::int), pg_temp.sfts(i.n),
       i.status_code, p.code, i.team_name, CASE WHEN i.n = 2 THEN 'Email' ELSE 'Manual' END,
       pg_temp.sfid('cuit', 'sjo', 1 + i.seq % 6), format('F%s', lpad(i.seq::text, 6, '0')), pg_temp.sfdate(40 + i.n::int), pg_temp.sfdate(35),
       (1500 * i.seq + 99.5)::text, (1290 * i.seq)::text, 'MXN', CASE WHEN i.n = 3 THEN 'NC' ELSE 'FC' END, '30 Days',
       (SELECT c.name FROM latam.app_countries c ORDER BY c.sort_order, c.name LIMIT 1),
       (SELECT b.name FROM latam.app_business_units b ORDER BY b.sort_order, b.name LIMIT 1),
       (SELECT e.name FROM latam.sjo_erp_systems e ORDER BY e.sort_order, e.name LIMIT 1),
       CASE WHEN i.n = 1 THEN format('45%s', lpad(i.seq::text, 8, '0')) END
FROM dmy_inv i
LEFT JOIN dmy_proc p0 ON p0.app = i.app AND p0.proc_no = 1 + (i.seq % p0.proc_count)
CROSS JOIN LATERAL (SELECT coalesce(i.process_code, p0.code) AS code) p
WHERE i.app = 'sjo';
SELECT pg_temp.load('sjo_invoice');

-- ---- ROSPBU invoices
INSERT INTO tx_rospbu_invoice (id, name, isdeleted, createddate, lastmodifieddate, rospbu_estado__c, rospbu_subproceso__c, rospbu_team__c, rospbu_source__c,
    rospbu_id_fiscal__c, rospbu_n_de_factura__c, rospbu_fecha_de_la_factura__c, rospbu_fecha_de_recibido__c, rospbu_total_de_la_factura__c, rospbu_subtotal__c,
    rospbu_moneda_de_la_factura__c, rospbu_tipo_de_documento__c, rospbu_expiry_days__c, rospbu_pais__c, rospbu_bu__c, rospbu_erp__c, rospbu_po_number__c)
SELECT pg_temp.sfid('inv', 'rospbu', i.seq), format('DMY-ROSPBU-%s', lpad(i.seq::text, 4, '0')), 'false', pg_temp.sfts(60 - i.state_no::int), pg_temp.sfts(i.n),
       i.status_code, p.code, i.team_name, CASE WHEN i.n = 2 THEN 'Email' ELSE 'Manual' END,
       pg_temp.sfid('cuit', 'rospbu', 1 + i.seq % 6), format('001-001-%s', lpad(i.seq::text, 7, '0')), pg_temp.sfdate(40 + i.n::int), pg_temp.sfdate(35),
       (2000 * i.seq + 10)::text, (1800 * i.seq)::text, 'USD', CASE WHEN i.n = 3 THEN 'Nota de Crédito' ELSE 'Factura' END, '30 Days',
       (SELECT c.name FROM latam.app_countries c ORDER BY c.sort_order, c.name LIMIT 1),
       (SELECT b.name FROM latam.app_business_units b ORDER BY b.sort_order, b.name LIMIT 1),
       (SELECT e.name FROM latam.sjo_erp_systems e ORDER BY e.sort_order, e.name LIMIT 1),
       CASE WHEN i.n = 1 THEN format('45%s', lpad(i.seq::text, 8, '0')) END
FROM dmy_inv i
LEFT JOIN dmy_proc p0 ON p0.app = i.app AND p0.proc_no = 1 + (i.seq % p0.proc_count)
CROSS JOIN LATERAL (SELECT coalesce(i.process_code, p0.code) AS code) p
WHERE i.app = 'rospbu';
SELECT pg_temp.load('rospbu_invoice');

-- ---- companion: the owner team (and GP stage) chosen above and an assignee (a member of that team) on most invoices
UPDATE latam.gp_invoice_app a SET team_id = i.team_id, stage = i.stage,
       assigned_user_id = CASE WHEN i.n <> 2 THEN (SELECT tm.user_id FROM latam.app_team_members tm WHERE tm.team_id = i.team_id ORDER BY tm.created_at, tm.user_id LIMIT 1) END
FROM dmy_inv i WHERE i.app = 'gpp' AND a.sf_id = pg_temp.sfid('inv', 'gpp', i.seq);
UPDATE latam.sjo_invoice_app a SET team_id = i.team_id,
       assigned_user_id = CASE WHEN i.n <> 2 THEN (SELECT tm.user_id FROM latam.app_team_members tm WHERE tm.team_id = i.team_id ORDER BY tm.created_at, tm.user_id LIMIT 1) END
FROM dmy_inv i WHERE i.app = 'sjo' AND a.sf_id = pg_temp.sfid('inv', 'sjo', i.seq);
UPDATE latam.rospbu_invoice_app a SET team_id = i.team_id,
       assigned_user_id = CASE WHEN i.n <> 2 THEN (SELECT tm.user_id FROM latam.app_team_members tm WHERE tm.team_id = i.team_id ORDER BY tm.created_at, tm.user_id LIMIT 1) END
FROM dmy_inv i WHERE i.app = 'rospbu' AND a.sf_id = pg_temp.sfid('inv', 'rospbu', i.seq);
UPDATE latam.rospbu_invoice_app a SET process_id = latam.ufn_lf_ref_id('process', s.rospbu_subproceso__c)
FROM latam.rospbu_invoice s WHERE s.id = a.sf_id AND s.id LIKE 'DMY%';

-- ---- coding lines (SJO / ROSPBU) and CCPP lines (GP): 2 lines on the first invoice of every status
INSERT INTO tx_sjo_code_table (id, name, isdeleted, createddate, sjo_linked_invoice__c, sjo_gl_account__c, sjo_cost_center__c, sjo_profit_center__c,
                                        sjo_description__c, sjo_amount__c)
SELECT pg_temp.sfid('code', 'sjo', i.seq * 10 + l), format('CT-%s-%s', i.seq, l), 'false', pg_temp.sfts(30), pg_temp.sfid('inv', 'sjo', i.seq),
       (610000 + l)::text, format('CC%s', 100 + l), format('PC%s', 200 + l), format('Coding line %s', l), ((1500 * i.seq + 99.5) / 2)::numeric(18,2)::text
FROM dmy_inv i CROSS JOIN generate_series(1, 2) l WHERE i.app = 'sjo' AND i.n = 1;
SELECT pg_temp.load('sjo_code_table');
INSERT INTO tx_rospbu_code_table (id, name, isdeleted, createddate, rospbu_linked_invoice__c, rospbu_gl_account__c, rospbu_cost_center__c,
                                           rospbu_profit_center__c, rospbu_description__c, rospbu_amount__c)
SELECT pg_temp.sfid('code', 'rospbu', i.seq * 10 + l), format('CT-%s-%s', i.seq, l), 'false', pg_temp.sfts(30), pg_temp.sfid('inv', 'rospbu', i.seq),
       (620000 + l)::text, format('CC%s', 300 + l), format('PC%s', 400 + l), format('Coding line %s', l), ((2000 * i.seq + 10) / 2)::numeric(18,2)::text
FROM dmy_inv i CROSS JOIN generate_series(1, 2) l WHERE i.app = 'rospbu' AND i.n = 1;
SELECT pg_temp.load('rospbu_code_table');
INSERT INTO tx_gp_ccpp (id, name, isdeleted, createddate, bmcrf_link_invoice__c, bmcrf_linea__c, bmcrf_nro_orden__c, bmcrf_tipo_orden__c,
                                 bmcrf_importe_linea__c, bmcrf_moneda__c, bmcrf_estado1__c, bmcrf_descripcion_linea__c, bmcrf_cuit__c)
SELECT pg_temp.sfid('ccpp', 'gpp', i.seq * 10 + l), format('CCPP-%s', lpad((i.seq * 10 + l)::text, 6, '0')), 'false', pg_temp.sfts(30),
       pg_temp.sfid('inv', 'gpp', i.seq), l::text, format('%s', 700000 + i.seq), 'OP', (500 * l + i.seq)::text, 'ARS', 'Abierto',
       format('CCPP line %s', l), format('30-%s-%s', lpad((71000000 + 1 + i.seq % 6)::text, 8, '0'), (1 + i.seq % 6) % 10)
FROM dmy_inv i CROSS JOIN generate_series(1, 2) l WHERE i.app = 'gpp' AND i.n = 1;
SELECT pg_temp.load('gp_ccpp');

COMMIT;
\echo 'latam dummy invoices loaded.'
