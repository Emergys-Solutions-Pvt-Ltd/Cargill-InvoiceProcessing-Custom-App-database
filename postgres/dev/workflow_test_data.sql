-- =====================================================================
-- LOCAL DEVELOPMENT ONLY - workflow test users, team memberships and invoices for phase 1 (status engine).
-- NEVER run against Supabase / the deployed database. The script refuses to run on a non-local server.
--   psql -h localhost -U postgres -d cargill_dev -v ON_ERROR_STOP=1 -f postgres/dev/workflow_test_data.sql
-- Idempotent: users by e-mail, memberships by module + e-mail, invoices by invoice_code (INV-<app>-9xxx).
-- Needs: deploy_schema.sql run with the workflow reference data loaded (applications GP, sjo, rospbu exist).
--
-- Where the values come from (the Salesforce sandbox sample bundle is not available yet, so no real records):
--   statuses, GP stages, processes / invoice types, pending / reject reasons, invoice types (GP), code types,
--   subprocesses, centers, DREI, ERPs, currencies, countries, BUs: sandbox picklists
--     (shared/project-details/picklists/sf-picklist-values.csv: BMCRF_GP_Invoice__c, SJO_Invoice__c, ROSPBU_Invoice__c);
--   teams: sandbox queue labels (vdi-readback/teams-queues.csv) = workflow reference data;
--   which team holds which status, and the flows per process / invoice type / path: BRDs 5.3 and 5.4.7
--     (shared/project-details/brd/src, brd-vdi/out); field shapes: shared/project-details/schema/data-dictionary.csv.
-- Countries / BUs / ERPs / vendors / stations are the ones already in the local database that also appear in the
-- sandbox picklists (no master data is added). Users are fictitious: no Salesforce ids, real names or real e-mails,
-- and no passwords (auth_provider AD): use their ids with the app.usp_* functions, or add your own user to a team.
-- Exception: the GP and SJO test users (wft.gp.*, wft.sjo.*) get the seeded demo password via workflow_test_logins_{gp,sjo}.sql
-- (LOCAL, H-OR-DB-005 / H-OR-DB-007).
-- =====================================================================
\set ON_ERROR_STOP on
SET client_min_messages = warning;

BEGIN;

DO $$
BEGIN
    IF coalesce(host(inet_server_addr()), 'local') NOT IN ('127.0.0.1', '::1', 'local') THEN
        RAISE EXCEPTION 'workflow_test_data.sql is for a LOCAL database only (server %).', inet_server_addr();
    END IF;
    IF (SELECT count(*) FROM latam_v3.app_applications WHERE code IN ('GP', 'sjo', 'rospbu')) < 3
       OR NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_transitions) THEN
        RAISE EXCEPTION 'Run deploy_schema.sql first (applications and workflow reference data are missing).';
    END IF;
END $$;

-- ---------------------------------------------------------------------
-- 1. Test users: one per team role, plus the per-invoice roles (Coding / Approval / Usuario de la BU)
-- ---------------------------------------------------------------------
CREATE TEMP TABLE wft_user (k text PRIMARY KEY, app text, name text, team text) ON COMMIT DROP;
INSERT INTO wft_user VALUES
    ('gp.reception',      'GP', 'WFT GP Reception',            'GP Reception Team'),
    ('gp.administrative', 'GP', 'WFT GP Administrative',       'GP Administrative Team'),
    ('gp.plantsup',       'GP', 'WFT GP PlantSupervisor',      'GP PlantSupervisor Team'),
    ('gp.commercial',     'GP', 'WFT GP Commercial',           'GP Commercial Team'),
    ('gp.buempapprover',  'GP', 'WFT GP BU Employee Approver', 'GP BU Employee Approver'),
    ('gp.buapprover',     'GP', 'WFT GP BU Approver',          'GP BU Approver Team'),
    ('gp.cbspoentry',     'GP', 'WFT GP CBS PO Entry',         'GP CBS PO Entry Team'),
    ('gp.bupoentry',      'GP', 'WFT GP BU PO Entry',          'GP BU PO Entry Team'),
    ('gp.processing',     'GP', 'WFT GP Processing',           'GP Processing Team'),
    ('gp.tax',            'GP', 'WFT GP Tax',                  'GP Tax Team'),
    ('gp.cbsapprover',    'GP', 'WFT GP CBS Approver',         'GP CBS Approver Team'),
    ('gp.buexception',    'GP', 'WFT GP BU Exception',         'GP BU Exception Team'),
    ('gp.cbsexception',   'GP', 'WFT GP CBS Exception',        'GP CBS Exception Team'),
    ('gp.scanning',       'GP', 'WFT GP Scanning',             'GP Scanning Team'),
    ('gp.associator',     'GP', 'WFT GP Associator',           'GP Associator Team'),
    ('gp.payer',          'GP', 'WFT GP Payer',                'GP Payer Team'),
    ('gp.superuser',      'GP', 'WFT GP Super User',           'GP Super User'),
    ('ros.indexing',      'rospbu', 'WFT ROSPBU Indexing',     'ROSPBU Indexing Team'),
    ('ros.requisition',   'rospbu', 'WFT ROSPBU Requisition',  'ROSPBU Requisition Team'),
    ('ros.vip',           'rospbu', 'WFT ROSPBU VIP',          'ROSPBU VIP Team'),
    ('ros.exception',     'rospbu', 'WFT ROSPBU Exception',    'ROSPBU Exception Team'),
    ('ros.superuser',     'rospbu', 'WFT ROSPBU Super User',   'ROSPBU Super User'),
    ('ros.coder',         'rospbu', 'WFT ROSPBU Coding User',  NULL),
    ('ros.approver',      'rospbu', 'WFT ROSPBU Approval User', NULL),
    ('ros.buuser',        'rospbu', 'WFT ROSPBU Usuario de la BU', NULL),
    ('sjo.indexing',      'sjo', 'WFT SJO Indexing',           'SJO Indexing Team'),
    ('sjo.indexingbu',    'sjo', 'WFT SJO Indexing BU',        'SJO Indexing BU Team'),
    ('sjo.requisition',   'sjo', 'WFT SJO Requisition',        'SJO Requisition Team'),
    ('sjo.vip',           'sjo', 'WFT SJO VIP',                'SJO VIP Team'),
    ('sjo.exception',     'sjo', 'WFT SJO Exception',          'SJO Exception Team'),
    ('sjo.superuser',     'sjo', 'WFT SJO Super User',         'SJO Super User'),
    ('sjo.coder',         'sjo', 'WFT SJO Coding User',        NULL),
    ('sjo.approver',      'sjo', 'WFT SJO Approval User',      NULL),
    ('sjo.buuser',        'sjo', 'WFT SJO Usuario de la BU',   NULL);

INSERT INTO latam_v3.app_auth_users (username, email, name, role, status, auth_provider)
SELECT 'wft.' || u.k, 'wft.' || u.k || '@example.test', u.name, 'User', 'Active', 'AD'
FROM wft_user u
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_users x WHERE lower(x.email) = lower('wft.' || u.k || '@example.test'));

-- GP test users: password sign-in with the seeded demo password (hash copied at run time)
\ir workflow_test_logins_gp.sql
-- SJO test users: the same (H-OR-DB-007)
\ir workflow_test_logins_sjo.sql
-- ROSPBU test users: the same (H-PO-PD-009)
\ir workflow_test_logins_rospbu.sql

INSERT INTO latam_v3.app_auth_user_applications (user_id, application_id)
SELECT x.id, a.id
FROM wft_user u
JOIN latam_v3.app_auth_users x ON lower(x.email) = lower('wft.' || u.k || '@example.test')
JOIN latam_v3.app_applications a ON a.code = u.app
WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_auth_user_applications ua WHERE ua.user_id = x.id AND ua.application_id = a.id);

-- Team membership in the application's base module (slug = application code), linked by user id
-- (needs common/shared/migrations/repoint_legacy_fks.sql on databases that still had the legacy app.users key)
INSERT INTO latam_v3.app_team_members (module_id, team_id, user_id, name, email, alias)
SELECT m.id, t.id, x.id, x.name, x.email, replace(u.k, '.', '')
FROM wft_user u
JOIN latam_v3.app_auth_users x ON lower(x.email) = lower('wft.' || u.k || '@example.test')
JOIN latam_v3.app_applications a ON a.code = u.app
JOIN latam_v3.app_modules m ON m.application_id = a.id AND m.slug = a.code
JOIN latam_v3.app_teams t ON t.name = u.team
WHERE u.team IS NOT NULL
  AND NOT EXISTS (SELECT 1 FROM latam_v3.app_team_members tm WHERE tm.module_id = m.id AND tm.team_id = t.id AND lower(tm.email) = lower(x.email));
-- Rows loaded by an earlier version of this script (membership by e-mail only): link the user id
UPDATE latam_v3.app_team_members tm SET user_id = x.id
FROM latam_v3.app_auth_users x
WHERE tm.user_id IS NULL AND lower(tm.email) = lower(x.email) AND x.email LIKE 'wft.%@example.test';

-- ---------------------------------------------------------------------
-- 2. Invoices: one per step of each flow, held by the team the BRD (5.4.7) gives for that status
--    i: invoice-specific columns as jsonb (only keys that exist on that app's table are used)
--    asg: per-invoice assignees {"ROLE_CODE": "<wft user key>"}
-- ---------------------------------------------------------------------
CREATE TEMP TABLE wft_inv (code text PRIMARY KEY, app text, process text, turn_down boolean, status text, stage text,
                           team text, amount numeric, currency text, days_ago integer, i jsonb, asg jsonb, note text) ON COMMIT DROP;

-- GP (processes BMCRF_Change_Process__c; Argentina; vendors by CUIT; code type CAE)
INSERT INTO wft_inv VALUES
 ('INV-GP-9001','GP','SOE',false,'None','None','GP Reception Team',1250000,'ARS',2,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","station":"ARG - Rosario Port","assign":"gp.reception"}',NULL,'Reception: send SOE to Administrative'),
 ('INV-GP-9002','GP','SOE',false,'Received','Pending for BU Admin Approval','GP Administrative Team',845300.5,'ARS',4,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","station":"ARG - Rosario Port"}',NULL,'Administrative: approve / reject'),
 ('INV-GP-9003','GP','SOE',false,'Received','Pending for BU PlantSupervisor Approval','GP PlantSupervisor Team',845300.5,'ARS',5,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","station":"ARG - Bahía Blanca","admin_approved":true}',NULL,'PlantSupervisor: approve -> Approved by BU'),
 ('INV-GP-9004','GP','SOE',false,'Approved by BU','Pending for Invoice Processing','GP Processing Team',2100000,'ARS',7,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","station":"ARG - Rosario Port"}',NULL,'Processing: VIP Control not done -> Processed blocked'),
 ('INV-GP-9005','GP','SOE',false,'VIP Control','Pending for Invoice Processing','GP Processing Team',2100000,'ARS',8,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","station":"ARG - Bahía Blanca","vip_control_done":true}',NULL,'Processing: VIP done -> Processed allowed'),
 ('INV-GP-9006','GP','CENTRAL-ELEVATOR',false,'None','None','GP Reception Team',5400000,'ARS',1,'{"invoice_type":"01-Factura Por Compras A","order_type":"ON","has_po":true,"po_number":"4500123456","producto":"SOJA"}',NULL,'Reception: Order Type ON -> Generar O6'),
 ('INV-GP-9007','GP','CENTRAL-ELEVATOR',false,'None','None','GP Reception Team',3100000,'ARS',1,'{"invoice_type":"01-Factura Por Compras A","order_type":"OP","producto":"MAIZ"}',NULL,'Reception: Order Type OP -> Pendiente de aplicar'),
 ('INV-GP-9008','GP','CENTRAL-ELEVATOR',false,'Generar O6','Associated','GP Associator Team',5400000,'ARS',3,'{"invoice_type":"01-Factura Por Compras A","order_type":"ON","has_po":true,"po_number":"4500123457","producto":"SOJA"}',NULL,'Associator'),
 ('INV-GP-9009','GP','CENTRAL-ELEVATOR',false,'Pending','Pending','GP Commercial Team',990000,'ARS',6,'{"invoice_type":"06-Factura B","producto":"TRIGO","pending_reason":"E6-Invoice Awaiting Approval"}',NULL,'Commercial: approve / reject'),
 ('INV-GP-9010','GP','CENTRAL-ELEVATOR',false,'Processed','Processed','GP Scanning Team',4300000,'ARS',10,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500123458","producto":"SOJA","vip_control_done":true}',NULL,'Scanning: Converted / Previous Team'),
 ('INV-GP-9011','GP','CENTRAL-ELEVATOR',false,'Facturas a pagar','Facturas a pagar','GP Payer Team',4300000,'ARS',12,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500123459","producto":"SOJA"}',NULL,'Payer with PO: Previous Team -> Associator'),
 ('INV-GP-9012','GP','CENTRAL-ELEVATOR',false,'Payment without association','Payment without association','GP Payer Team',780000,'ARS',13,'{"invoice_type":"01-Factura Por Compras A","producto":"MAIZ"}',NULL,'Payer without PO: Payed not offered; Previous Team -> Processing'),
 ('INV-GP-9013','GP','CENTRAL-ELEVATOR',false,'Payed','Payed','GP Payer Team',650000,'ARS',30,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500123460","producto":"SORGO","is_invoice_paid":true}',NULL,'Closed'),
 ('INV-GP-9014','GP','JDE',false,'None','None','GP Reception Team',157800,'ARS',1,'{"invoice_type":"01-Factura Por Compras A","sub_process":"SERVICIOS DEL EXTERIOR","branch_plant":"100T0102"}',NULL,'Reception: JDE -> Pre-Matching'),
 ('INV-GP-9015','GP','JDE',false,'Pre-Matching','Pending for Invoice Processing','GP Processing Team',157800,'ARS',3,'{"invoice_type":"01-Factura Por Compras A","sub_process":"SERVICIOS DEL EXTERIOR","branch_plant":"100T0102","vip_control_done":true}',NULL,'Processing: Re-Send / Approval In JDE / Withholding Confirmation'),
 ('INV-GP-9016','GP','JDE',false,'Withholding Confirmation','Withholding Confirmation','GP Tax Team',412000,'ARS',5,'{"invoice_type":"01-Factura Por Compras A","sub_process":"LEGALES","branch_plant":"100T0105"}',NULL,'Tax: -> Withholding Confirmed'),
 ('INV-GP-9017','GP','JDE',false,'Withholding Confirmed','Withholding Confirmed','GP Processing Team',412000,'ARS',6,'{"invoice_type":"01-Factura Por Compras A","sub_process":"LEGALES","branch_plant":"100T0105","vip_control_done":true}',NULL,'Processing: only Processed'),
 ('INV-GP-9018','GP','JDE',false,'Re-Send','Re-Send','GP CBS Approver Team',230500,'ARS',9,'{"invoice_type":"01-Factura Por Compras A","sub_process":"SEGUROS","branch_plant":"100T0106","vip_control_done":true}',NULL,'CBS Approver'),
 ('INV-GP-9019','GP','JDE',false,'Pending','Pending','GP BU Exception Team',98000,'ARS',4,'{"invoice_type":"01-Factura Por Compras A","sub_process":"DESPACHOS","branch_plant":"100T0107","pending_reason":"E3-Quantity Mismatch"}',NULL,'BU Exception: -> Pre-Matching'),
 ('INV-GP-9020','GP','PO-ENTRY',false,'Received','Pending for PO Entry','GP CBS PO Entry Team',1840000,'ARS',2,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500223311","branch_plant":"100T0108"}',NULL,'CBS PO Entry: PO Ready to Charge / Charged PO'),
 ('INV-GP-9021','GP','PO-ENTRY',false,'Charged PO','Pending for PO Entry','GP CBS PO Entry Team',1840000,'ARS',4,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500223312","branch_plant":"100T0108"}',NULL,'CBS PO Entry: Pre-Matching needs all POs approved'),
 ('INV-GP-9022','GP','PO-ENTRY',false,'Pending','Pending','GP CBS Exception Team',560000,'ARS',8,'{"invoice_type":"01-Factura Por Compras A","has_po":true,"po_number":"4500223313","pending_reason":"E2-Missing/Issues with- PO or Contract or WBS #"}',NULL,'CBS Exception: Pre-Matching / Rejected'),
 ('INV-GP-9023','GP','GLUCOVIL',false,'Pending for Approval','Pending for BU Employee Approval','GP BU Employee Approver',275000,'ARS',3,'{"invoice_type":"11-Factura Por Compras C","center":"Compras materias primas"}',NULL,'BU Employee Approver: approve -> Pre-Matching'),
 ('INV-GP-9024','GP','GLUCOVIL',false,'Manual AFIP','Manual AFIP','GP CBS Approver Team',275000,'ARS',9,'{"invoice_type":"11-Factura Por Compras C","center":"Laboratorio","vip_control_done":true}',NULL,'CBS Approver (Glucovil)'),
 ('INV-GP-9025','GP','PROVIMI',false,'Received','Pending for BU Approval','GP BU Approver Team',332000,'ARS',2,'{"invoice_type":"01-Factura Por Compras A","center":"Mantenimiento"}',NULL,'BU Approver: approve -> Pre-Matching'),
 ('INV-GP-9026','GP','PROVIMI',false,'Waiting for Scanning','Waiting for Scanning','GP Scanning Team',332000,'ARS',11,'{"invoice_type":"01-Factura Por Compras A","center":"Mantenimiento","vip_control_done":true}',NULL,'Scanning (Provimi)'),
 ('INV-GP-9027','GP','JDE',false,'BOT Scanning','BOT Scanning','GP Scanning Team',64000,'ARS',0,'{"invoice_type":"01-Factura Por Compras A"}',NULL,'Scanning on BOT Scanning: only Previous Team'),
 ('INV-GP-9028','GP','SOE',false,'Converted','Converted','GP Scanning Team',720000,'ARS',40,'{"invoice_type":"01-Factura Por Compras A","sub_process":"FLETES","vip_control_done":true}',NULL,'Closed'),
 ('INV-GP-9029','GP','PROVIMI',false,'Rejected','Rejected','GP Reception Team',15000,'ARS',20,'{"invoice_type":"01-Factura Por Compras A","reject_reason":"R15-Duplicate Invoice"}',NULL,'Closed'),
 ('INV-GP-9030','GP','JDE',false,'Pending','Pending','GP Processing Team',143000,'USD',5,'{"invoice_type":"14 FACTURA DEL EXTERIOR (Aduana X)","sub_process":"SERVICIOS DEL EXTERIOR","pending_reason":"E8-Invoice needs GL"}',NULL,'Processing on Pending');

-- ROSPBU (Tipo de registro PO / Direct Voucher / Financial Order; Pais Chile / Uruguay / Paraguay / USA)
INSERT INTO wft_inv VALUES
 ('INV-ROSPBU-9001','rospbu','PO',false,'Indexing',NULL,'ROSPBU Indexing Team',18450000,'CLP',1,'{"country":"Chile","bu":"GOSC","erp":"SAP","po_number":"4500991001","tipo_operacion":"Compra"}',NULL,'Indexing PO: Pending VIP needs PO Complete'),
 ('INV-ROSPBU-9002','rospbu','DIRECT-VOUCHER',false,'Indexing',NULL,'ROSPBU Indexing Team',3250.75,'USD',1,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}',NULL,'Indexing DV Normal: Pending Coding needs a Coding User'),
 ('INV-ROSPBU-9003','rospbu','DIRECT-VOUCHER',true,'Indexing',NULL,'ROSPBU Indexing Team',1980,'USD',1,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}',NULL,'Indexing DV Turn Down'),
 ('INV-ROSPBU-9004','rospbu','FINANCIAL-ORDER',false,'Indexing',NULL,'ROSPBU Indexing Team',7400000,'CLP',2,'{"country":"Chile","bu":"GOSC","erp":"SAP"}',NULL,'Indexing FO Normal'),
 ('INV-ROSPBU-9005','rospbu','FINANCIAL-ORDER',true,'Indexing',NULL,'ROSPBU Indexing Team',5600000,'CLP',2,'{"country":"Chile","bu":"GOSC","erp":"SAP"}',NULL,'Indexing FO Turn Down'),
 ('INV-ROSPBU-9006','rospbu','DIRECT-VOUCHER',false,'Pending Coding',NULL,'ROSPBU Indexing Team',2875.4,'USD',3,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}','{"CODING_USER":"ros.coder"}','Coding User: Coding Complete -> Pending Approval or Skip Approval'),
 ('INV-ROSPBU-9007','rospbu','FINANCIAL-ORDER',false,'Pending Coding',NULL,'ROSPBU Indexing Team',9100000,'CLP',3,'{"country":"Chile","bu":"GOSC","erp":"SAP"}','{"CODING_USER":"ros.coder"}','Coding User FO: -> Pending OF Creation'),
 ('INV-ROSPBU-9008','rospbu','DIRECT-VOUCHER',false,'Pending Approval',NULL,'ROSPBU Indexing Team',4120,'USD',4,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}','{"CODING_USER":"ros.coder","APPROVAL_USER":"ros.approver"}','Approval User: Approve / Return (comment)'),
 ('INV-ROSPBU-9009','rospbu','FINANCIAL-ORDER',false,'Pending OF Creation',NULL,'ROSPBU Requisition Team',9100000,'CLP',5,'{"country":"Chile","bu":"GOSC","erp":"SAP"}','{"CODING_USER":"ros.coder"}','Requisition Normal'),
 ('INV-ROSPBU-9010','rospbu','FINANCIAL-ORDER',true,'Pending OF Approval',NULL,'ROSPBU Requisition Team',5600000,'CLP',6,'{"country":"Chile","bu":"GOSC","erp":"SAP"}',NULL,'FO approval in the ERP (no user options; Super User: current only)'),
 ('INV-ROSPBU-9011','rospbu','PO',false,'Pending VIP',NULL,'ROSPBU VIP Team',18450000,'CLP',4,'{"country":"Chile","bu":"GOSC","erp":"SAP","po_number":"4500991002","numero_documento":"5100004411"}',NULL,'VIP: Completed allowed (N° de documento present)'),
 ('INV-ROSPBU-9012','rospbu','DIRECT-VOUCHER',true,'Pending VIP',NULL,'ROSPBU VIP Team',1980,'USD',3,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}',NULL,'VIP Turn Down: Completed needs N° de documento'),
 ('INV-ROSPBU-9013','rospbu','DIRECT-VOUCHER',false,'Pending Exception',NULL,'ROSPBU VIP Team',3900,'USD',5,'{"country":"United States","bu":"CFN","erp":"SAP","general_comment":"E4-Price Mismatch"}','{"BU_USER":"ros.buuser"}','Usuario de la BU: -> Exception'),
 ('INV-ROSPBU-9014','rospbu','FINANCIAL-ORDER',false,'Exception',NULL,'ROSPBU Exception Team',6200000,'CLP',7,'{"country":"Chile","bu":"GOSC","erp":"SAP"}',NULL,'Exception Team FO Normal'),
 ('INV-ROSPBU-9015','rospbu','PO',false,'Completed',NULL,'ROSPBU VIP Team',12300000,'CLP',25,'{"country":"Chile","bu":"GOSC","erp":"SAP","po_number":"4500991003","numero_documento":"5100004398"}',NULL,'Closed (Super User may reopen)'),
 ('INV-ROSPBU-9016','rospbu','DIRECT-VOUCHER',false,'Rejected',NULL,'ROSPBU Indexing Team',450,'USD',15,'{"country":"Uruguay","bu":"CFN","erp":"JD Edwards"}',NULL,'Closed'),
 ('INV-ROSPBU-9017','rospbu','PO',false,'Received',NULL,'ROSPBU Indexing Team',52000000,'PYG',2,'{"country":"Paraguay","bu":"GOSC","erp":"JD Edwards","po_number":"4500991004","timbrado":"16012345"}',NULL,'Paraguay status: no transitions seeded yet (ROSPBU-Q52/Q53)');

-- SJO (Tipo de registro PO / Direct Voucher / Financial Order; Pais Costa Rica / Guatemala / Honduras / Nicaragua)
INSERT INTO wft_inv VALUES
 ('INV-SJO-9001','sjo','PO',false,'Indexing',NULL,'SJO Indexing Team',1520000,'CRC',1,'{"country":"Costa Rica","bu":"GOSC","erp":"SAP","id_fiscal":"3101123456"}',NULL,'Indexing PO -> Pending VIP'),
 ('INV-SJO-9002','sjo','DIRECT-VOUCHER',false,'Indexing',NULL,'SJO Indexing Team',8450,'GTQ',1,'{"country":"Guatemala","bu":"GOSC","erp":"SAP","id_fiscal":"1234567K"}',NULL,'Indexing DV Normal -> Pending Coding'),
 ('INV-SJO-9003','sjo','DIRECT-VOUCHER',true,'Indexing',NULL,'SJO Indexing Team',3100,'USD',1,'{"country":"Honduras","bu":"CFN","erp":"JD Edwards","id_fiscal":"08019012345678"}',NULL,'Indexing DV Turn Down -> Pending VIP; exceptions to Exception Team only'),
 ('INV-SJO-9004','sjo','FINANCIAL-ORDER',false,'Indexing',NULL,'SJO Indexing Team',265000,'NIO',2,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012345"}',NULL,'Indexing FO Normal'),
 ('INV-SJO-9005','sjo','FINANCIAL-ORDER',true,'Indexing',NULL,'SJO Indexing Team',198000,'NIO',2,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012346"}',NULL,'Indexing FO Turn Down -> Pending OF Creation / Approval'),
 ('INV-SJO-9006','sjo','DIRECT-VOUCHER',false,'Indexing BU',NULL,'SJO Indexing BU Team',2750,'USD',1,'{"country":"Costa Rica","bu":"GOSC","erp":"SAP","id_fiscal":"3101654321"}',NULL,'Indexing BU (OnBase): also -> Indexing'),
 ('INV-SJO-9007','sjo','DIRECT-VOUCHER',false,'Pending Coding',NULL,'SJO Indexing Team',8450,'GTQ',3,'{"country":"Guatemala","bu":"GOSC","erp":"SAP","id_fiscal":"1234567K"}','{"CODING_USER":"sjo.coder"}','Coding User DV'),
 ('INV-SJO-9008','sjo','FINANCIAL-ORDER',false,'Pending Coding',NULL,'SJO Indexing Team',265000,'NIO',3,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012345"}','{"CODING_USER":"sjo.coder"}','Coding User FO -> Pending OF Creation'),
 ('INV-SJO-9009','sjo','DIRECT-VOUCHER',false,'Pending Approval',NULL,'SJO Indexing Team',9800,'GTQ',4,'{"country":"Guatemala","bu":"GOSC","erp":"SAP","id_fiscal":"7654321K"}','{"CODING_USER":"sjo.coder","APPROVAL_USER":"sjo.approver"}','Approval User: approve / return'),
 ('INV-SJO-9010','sjo','FINANCIAL-ORDER',false,'Pending OF Creation',NULL,'SJO Requisition Team',265000,'NIO',5,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012345"}','{"CODING_USER":"sjo.coder"}','Requisition'),
 ('INV-SJO-9011','sjo','FINANCIAL-ORDER',true,'Pending OF Approval',NULL,'SJO Requisition Team',198000,'NIO',6,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012346"}',NULL,'ERP approval (not seeded, SJO upload out of scope)'),
 ('INV-SJO-9012','sjo','PO',false,'Pending VIP',NULL,'SJO VIP Team',1520000,'CRC',4,'{"country":"Costa Rica","bu":"GOSC","erp":"SAP","id_fiscal":"3101123456"}',NULL,'VIP: Completed needs N° de documento in the request'),
 ('INV-SJO-9013','sjo','DIRECT-VOUCHER',false,'Pending Exception',NULL,'SJO VIP Team',4300,'USD',5,'{"country":"Honduras","bu":"CFN","erp":"JD Edwards","id_fiscal":"08019012345679"}','{"BU_USER":"sjo.buuser"}','Usuario de la BU -> Exception'),
 ('INV-SJO-9014','sjo','FINANCIAL-ORDER',false,'Exception',NULL,'SJO Exception Team',310000,'NIO',7,'{"country":"Nicaragua","bu":"CFN","erp":"SAP","id_fiscal":"J0310000012347"}',NULL,'Exception Team'),
 ('INV-SJO-9015','sjo','PO',false,'Completed',NULL,'SJO VIP Team',2240000,'CRC',25,'{"country":"Costa Rica","bu":"GOSC","erp":"SAP","id_fiscal":"3101123457"}',NULL,'Closed'),
 ('INV-SJO-9016','sjo','DIRECT-VOUCHER',false,'Rejected',NULL,'SJO Indexing Team',120,'USD',15,'{"country":"Guatemala","bu":"GOSC","erp":"SAP","id_fiscal":"1234567K"}',NULL,'Closed');

-- Shared lookups for the insert statements
CREATE TEMP VIEW wft_inv_x AS
SELECT w.*, a.id AS app_id, m.id AS module_id, p.id AS process_id, t.id AS team_id,
       (SELECT v.id FROM latam_v3.app_vendors v ORDER BY v.cuit OFFSET (abs(hashtext(w.code)) % greatest((SELECT count(*) FROM latam_v3.app_vendors), 1)) LIMIT 1) AS vendor_id,
       (SELECT s.id FROM latam_v3.app_country_stations s WHERE s.display_name = w.i ->> 'station') AS station_id,
       (SELECT c.id FROM latam_v3.app_countries c WHERE c.name = w.i ->> 'country') AS country_id,
       (SELECT b.id FROM latam_v3.app_business_units b WHERE b.code = w.i ->> 'bu') AS bu_id,
       (SELECT e.id FROM latam_v3.sjo_erp_systems e WHERE e.name = w.i ->> 'erp') AS erp_id,
       (SELECT x.id FROM latam_v3.app_auth_users x WHERE lower(x.email) = lower('wft.' || (w.i ->> 'assign') || '@example.test')) AS assigned_id,
       current_date - w.days_ago AS reception,
       lpad((abs(hashtext(w.code)) % 9000 + 1000)::text, 5, '0') AS n1,
       lpad((abs(hashtext(w.code || 'x')) % 99999999)::text, 8, '0') AS n2
FROM wft_inv w
JOIN latam_v3.app_applications a ON a.code = w.app
JOIN latam_v3.app_modules m ON m.application_id = a.id AND m.slug = a.code
JOIN latam_v3.app_processes p ON p.code = w.process
JOIN latam_v3.app_teams t ON t.name = w.team;

DO $$
DECLARE v_missing text;
BEGIN
    SELECT string_agg(code, ', ') INTO v_missing FROM wft_inv w
    WHERE NOT EXISTS (SELECT 1 FROM wft_inv_x x WHERE x.code = w.code)
       OR NOT EXISTS (SELECT 1 FROM latam_v3.app_workflow_states s JOIN latam_v3.app_applications a ON a.id = s.application_id
                      WHERE a.code = w.app AND s.kind = 'STATUS' AND s.status_code = w.status);
    IF v_missing IS NOT NULL THEN
        RAISE EXCEPTION 'Test data refers to an unknown module, process, team or status: %', v_missing;
    END IF;
END $$;

INSERT INTO latam_v3.gpp_invoices (invoice_code, module_id, vendor_id, station_id, first_invoice_number, second_invoice_number,
    invoice_date, currency_code, amount, status, stage, reception_date, process_id, team_id, assigned_user_id, additional_info,
    invoice_type, code_type, cae_number, sub_process, order_type, has_po, po_number, producto, branch_plant, center,
    pending_reason, reject_reason, vip_control_done, admin_approved_date, is_invoice_paid, drei)
SELECT x.code, x.module_id, x.vendor_id, x.station_id, x.n1, x.n2, x.reception - 3, x.currency, x.amount, x.status, x.stage,
       x.reception, x.process_id, x.team_id, x.assigned_id, 'Workflow test data: ' || x.note,
       x.i ->> 'invoice_type', 'CAE', 70000000000000 + abs(hashtext(x.code)) % 1000000, x.i ->> 'sub_process', x.i ->> 'order_type',
       coalesce((x.i ->> 'has_po')::boolean, false), x.i ->> 'po_number', x.i ->> 'producto', x.i ->> 'branch_plant', x.i ->> 'center',
       x.i ->> 'pending_reason', x.i ->> 'reject_reason', coalesce((x.i ->> 'vip_control_done')::boolean, false),
       CASE WHEN (x.i ->> 'admin_approved')::boolean THEN x.reception::timestamptz END,
       coalesce((x.i ->> 'is_invoice_paid')::boolean, false), 'NOR (default)'
FROM wft_inv_x x
WHERE x.app = 'GP' AND NOT EXISTS (SELECT 1 FROM latam_v3.gpp_invoices g WHERE g.invoice_code = x.code);

INSERT INTO latam_v3.sjo_invoices (invoice_code, module_id, vendor_id, first_invoice_number, second_invoice_number, invoice_date,
    currency_code, amount, status, reception_date, process_id, team_id, additional_info, country_id, business_unit_id,
    erp_system_id, id_fiscal, flow_turn_down)
SELECT x.code, x.module_id, x.vendor_id, x.n1, x.n2, x.reception - 3, x.currency, x.amount, x.status, x.reception,
       x.process_id, x.team_id, 'Workflow test data: ' || x.note, x.country_id, x.bu_id, x.erp_id, x.i ->> 'id_fiscal', x.turn_down
FROM wft_inv_x x
WHERE x.app = 'sjo' AND NOT EXISTS (SELECT 1 FROM latam_v3.sjo_invoices s WHERE s.invoice_code = x.code);

INSERT INTO latam_v3.rospbu_invoices (invoice_code, module_id, vendor_id, first_invoice_number, second_invoice_number, invoice_date,
    currency_code, amount, status, reception_date, process_id, team_id, additional_info, country_id, business_unit_id,
    erp_system_id, po_number, numero_documento, tipo_operacion, timbrado, general_comment, flow_turn_down)
SELECT x.code, x.module_id, x.vendor_id, x.n1, x.n2, x.reception - 3, x.currency, x.amount, x.status, x.reception,
       x.process_id, x.team_id, 'Workflow test data: ' || x.note, x.country_id, x.bu_id, x.erp_id, x.i ->> 'po_number',
       x.i ->> 'numero_documento', x.i ->> 'tipo_operacion', x.i ->> 'timbrado', x.i ->> 'general_comment', x.turn_down
FROM wft_inv_x x
WHERE x.app = 'rospbu' AND NOT EXISTS (SELECT 1 FROM latam_v3.rospbu_invoices r WHERE r.invoice_code = x.code);

-- Per-invoice assignees (Coding User, Approval User, Usuario de la BU)
INSERT INTO latam_v3.app_invoice_assignees (application_id, invoice_id, role_id, user_id)
SELECT x.app_id, inv.id, r.id, u.id
FROM wft_inv_x x
CROSS JOIN LATERAL jsonb_each_text(coalesce(x.asg, '{}'::jsonb)) a (role_code, user_key)
JOIN latam_v3.app_workflow_roles r ON r.application_id = x.app_id AND r.code = a.role_code
JOIN latam_v3.app_auth_users u ON lower(u.email) = lower('wft.' || a.user_key || '@example.test')
JOIN LATERAL (SELECT id FROM latam_v3.gpp_invoices WHERE invoice_code = x.code
              UNION ALL SELECT id FROM latam_v3.sjo_invoices WHERE invoice_code = x.code
              UNION ALL SELECT id FROM latam_v3.rospbu_invoices WHERE invoice_code = x.code) inv ON true
ON CONFLICT (application_id, invoice_id, role_id) DO NOTHING;

COMMIT;

-- Summary
SELECT a.code AS app,
       (SELECT count(*) FROM latam_v3.app_auth_users u JOIN latam_v3.app_auth_user_applications ua ON ua.user_id = u.id
        WHERE ua.application_id = a.id AND u.email LIKE 'wft.%@example.test') AS test_users,
       CASE a.code WHEN 'GP' THEN (SELECT count(*) FROM latam_v3.gpp_invoices WHERE invoice_code LIKE 'INV-GP-9%')
                   WHEN 'sjo' THEN (SELECT count(*) FROM latam_v3.sjo_invoices WHERE invoice_code LIKE 'INV-SJO-9%')
                   ELSE (SELECT count(*) FROM latam_v3.rospbu_invoices WHERE invoice_code LIKE 'INV-ROSPBU-9%') END AS test_invoices
FROM latam_v3.app_applications a WHERE a.code IN ('GP', 'sjo', 'rospbu') ORDER BY 1;
