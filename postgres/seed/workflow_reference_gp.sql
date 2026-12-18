-- =====================================================================
-- Workflow reference data: GP (application code GP). Insert-only, re-runnable.
-- Sources: GP BRD v1.0 5.3 (teams and roles), 5.4.7 (status changes by team), 5.6 (Status and Stage).
-- Rows that could not be mapped are listed in shared/project-details/database-2-continuity.md.
-- No Salesforce ids, queue developer names or e-mail addresses.
-- =====================================================================
\ir _reference_helpers.sql

DO $$
BEGIN

-- Status vocabulary: 34 statuses + stage-only values (5.6)
PERFORM pg_temp.wf_status(ARRAY[
    'None', 'Received', 'Approved by BU', 'Pending for Approval', 'Pre-Matching', 'PO Ready to Charge', 'Charged PO',
    'VIP Control', 'Invoice Ready to Match', 'Aprobaciones FTS', 'Aprobacion vouchers', 'Error AFIP', 'Re-Send',
    'Approval In JDE', 'Manual AFIP', 'Withholding Confirmation', 'Withholding Confirmed', 'Processed',
    'Waiting for Scanning', 'BOT Scanning', 'BOT Invoice capturing', 'Converted', 'Generar O6', 'Pendiente de aplicar',
    'Associated', 'Payment without association', 'Paid Pending of association', 'Facturas a pagar', 'X1 a liberar',
    'Payed', 'Pending', 'Pending for BU Employee Approval', 'Facturas a rechazar', 'Rejected',
    'Pending for BU Admin Approval', 'Pending for BU PlantSupervisor Approval', 'Pending for BU Commercial Approval',
    'Pending with Commercial', 'Pending for BU Approval', 'Pending for PO Entry', 'Pending for Invoice Processing']);

-- Teams (5.3)
PERFORM pg_temp.wf_teams('GP',
    ARRAY['GP Reception Team', 'GP Administrative Team', 'GP PlantSupervisor Team', 'GP Commercial Team',
          'GP BU Employee Approver', 'GP BU Approver Team', 'GP CBS PO Entry Team', 'GP BU PO Entry Team',
          'GP Processing Team', 'GP Tax Team', 'GP CBS Approver Team', 'GP BU Exception Team', 'GP CBS Exception Team',
          'GP Scanning Team', 'GP Associator Team', 'GP Payer Team', 'GP Super User'],
    ARRAY['WORK', 'APPROVER', 'APPROVER', 'APPROVER', 'APPROVER', 'APPROVER', 'WORK', 'READ_ONLY', 'WORK', 'WORK', 'WORK',
          'EXCEPTION', 'EXCEPTION', 'WORK', 'WORK', 'WORK', 'SUPER_USER']);

-- Processes (5.3 process flows)
PERFORM pg_temp.wf_processes('GP',
    ARRAY['SOE', 'CENTRAL-ELEVATOR', 'JDE', 'PO-ENTRY', 'GLUCOVIL', 'PROVIMI'],
    ARRAY['SOE', 'Central Elevator', 'JDE', 'PO Entry', 'Glucovil', 'Provimi']);

-- Statuses and stages (5.6)
PERFORM pg_temp.wf_states('GP', 'STATUS', ARRAY[
    'None', 'Received', 'Approved by BU', 'Pending for Approval', 'Pre-Matching', 'PO Ready to Charge', 'Charged PO',
    'VIP Control', 'Invoice Ready to Match', 'Aprobaciones FTS', 'Aprobacion vouchers', 'Error AFIP', 'Re-Send',
    'Approval In JDE', 'Manual AFIP', 'Withholding Confirmation', 'Withholding Confirmed', 'Processed',
    'Waiting for Scanning', 'BOT Scanning', 'BOT Invoice capturing', 'Converted', 'Generar O6', 'Pendiente de aplicar',
    'Associated', 'Payment without association', 'Paid Pending of association', 'Facturas a pagar', 'X1 a liberar',
    'Payed', 'Pending', 'Pending for BU Employee Approval', 'Facturas a rechazar', 'Rejected'],
    p_initial => ARRAY['None'], p_closed => ARRAY['Converted', 'Payed', 'Rejected']);
PERFORM pg_temp.wf_states('GP', 'STAGE', ARRAY[
    'None', 'BOT Scanning', 'BOT Invoice capturing', 'Pending for BU Admin Approval', 'Pending for BU PlantSupervisor Approval',
    'Pending for BU Commercial Approval', 'Pending with Commercial', 'Pending for BU Approval', 'Pending for BU Employee Approval',
    'Pending for Approval', 'Pending for PO Entry', 'Pending for Invoice Processing', 'Re-Send', 'Approval In JDE', 'Manual AFIP',
    'Withholding Confirmation', 'Withholding Confirmed', 'Error AFIP', 'Processed', 'Waiting for Scanning', 'Converted',
    'Associated', 'Generar O6', 'Pendiente de aplicar', 'Facturas a pagar', 'X1 a liberar', 'Paid Pending of association',
    'Payment without association', 'Payed', 'Pending', 'Rejected'],
    p_initial => ARRAY['None'], p_closed => ARRAY['Converted', 'Payed', 'Rejected']);

-- Roles (5.3): one TEAM role per team; Super User acts as the owning team; GP assign-to user
PERFORM pg_temp.wf_roles('GP', ARRAY[
    ['RECEPTION',            'Reception',            'TEAM', 'GP Reception Team',       '', '50', ''],
    ['ADMINISTRATIVE',       'Administrative',       'TEAM', 'GP Administrative Team',  '', '50', ''],
    ['PLANT_SUPERVISOR',     'PlantSupervisor',      'TEAM', 'GP PlantSupervisor Team', '', '50', ''],
    ['COMMERCIAL',           'Commercial',           'TEAM', 'GP Commercial Team',      '', '50', ''],
    ['BU_EMPLOYEE_APPROVER', 'BU Employee Approver', 'TEAM', 'GP BU Employee Approver', '', '50', ''],
    ['BU_APPROVER',          'BU Approver',          'TEAM', 'GP BU Approver Team',     '', '50', ''],
    ['CBS_PO_ENTRY',         'CBS PO Entry',         'TEAM', 'GP CBS PO Entry Team',    '', '50', ''],
    ['BU_PO_ENTRY',          'BU PO Entry',          'TEAM', 'GP BU PO Entry Team',     '', '50', ''],
    ['PROCESSING',           'Processing',           'TEAM', 'GP Processing Team',      '', '50', ''],
    ['TAX',                  'Tax',                  'TEAM', 'GP Tax Team',             '', '50', ''],
    ['CBS_APPROVER',         'CBS Approver',         'TEAM', 'GP CBS Approver Team',    '', '50', ''],
    ['BU_EXCEPTION',         'BU Exception',         'TEAM', 'GP BU Exception Team',    '', '50', ''],
    ['CBS_EXCEPTION',        'CBS Exception',        'TEAM', 'GP CBS Exception Team',   '', '50', ''],
    ['SCANNING',             'Scanning',             'TEAM', 'GP Scanning Team',        '', '50', ''],
    ['ASSOCIATOR',           'Associator',           'TEAM', 'GP Associator Team',      '', '50', ''],
    ['PAYER',                'Payer',                'TEAM', 'GP Payer Team',           '', '50', ''],
    ['ASSIGNED_USER',        'Assigned user',        'ASSIGNEE', '', 'ASSIGNED_USER',    '80', ''],
    ['SUPER_USER',           'Super User',           'SUPER_USER', 'GP Super User',     '', '90', 'true'],
    ['SYSTEM',               'File upload / bot',    'SYSTEM', '', '',                  '999', '']]);

-- Transitions (5.4.7; stages from 5.6). Every team row requires the invoice to be owned by that team (set at the end).
-- Reception
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Received}', 'GP-BRD 5.4.7 Reception (SOE)', p_process => 'SOE', p_next => 'GP Administrative Team', p_stage => 'Pending for BU Admin Approval');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Generar O6}', 'GP-BRD 5.4.7 Reception (CE)', p_process => 'CENTRAL-ELEVATOR', p_next => 'GP Associator Team', p_stage => 'Associated', p_guards => '{ORDER_TYPE_ON}', p_notes => 'BRD: Received routes Order Type ON to Associator as Generar O6');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pendiente de aplicar}', 'GP-BRD 5.4.7 Reception (CE)', p_process => 'CENTRAL-ELEVATOR', p_next => 'GP Associator Team', p_stage => 'Associated', p_guards => '{ORDER_TYPE_OP}', p_notes => 'BRD: Received routes Order Type OP to Associator as Pendiente de aplicar');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 Reception (CE)', p_process => 'CENTRAL-ELEVATOR', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 Reception (JDE)', p_process => 'JDE', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Received}', 'GP-BRD 5.4.7 Reception (PO Entry)', p_process => 'PO-ENTRY', p_next => 'GP CBS PO Entry Team', p_stage => 'Pending for PO Entry');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pending for Approval}', 'GP-BRD 5.4.7 Reception (Glucovil)', p_process => 'GLUCOVIL', p_next => 'GP BU Employee Approver', p_stage => 'Pending for BU Employee Approval', p_notes => 'BRD: Received routes to BU Employee Approver as Pending for Approval');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 Reception (Glucovil)', p_process => 'GLUCOVIL', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Received}', 'GP-BRD 5.4.7 Reception (Provimi)', p_process => 'PROVIMI', p_next => 'GP BU Approver Team', p_stage => 'Pending for BU Approval');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 Reception (Provimi)', p_process => 'PROVIMI', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{BOT Scanning}', 'GP-BRD 5.4.7 Reception (all)', p_next => 'GP Scanning Team', p_stage => 'BOT Scanning');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{None}', 'GP-BRD 5.4.7 Reception (all)', p_stage => 'None');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Pending}', 'GP-BRD 5.4.7 Reception (all)', p_stage => 'Pending', p_guards => '{PENDING_REASON}');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Rejected}', 'GP-BRD 5.4.7 Reception (all)', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('RECEPTION', NULL, '{Facturas a rechazar}', 'GP-BRD 5.4.7 Reception (all)', p_guards => '{REJECT_REASON}');

-- Business approvers (Approve / Reject)
PERFORM pg_temp.wf_add('ADMINISTRATIVE', 'Received', '{Received}', 'GP-BRD 5.4.7 Administrative', p_process => 'SOE', p_action => 'APPROVE', p_next => 'GP PlantSupervisor Team', p_stage => 'Pending for BU PlantSupervisor Approval');
PERFORM pg_temp.wf_add('ADMINISTRATIVE', 'Received', '{Rejected}', 'GP-BRD 5.4.7 Administrative', p_process => 'SOE', p_action => 'REJECT', p_next => 'GP Reception Team', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('PLANT_SUPERVISOR', 'Received', '{Approved by BU}', 'GP-BRD 5.4.7 PlantSupervisor', p_process => 'SOE', p_action => 'APPROVE', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('PLANT_SUPERVISOR', 'Received', '{Rejected}', 'GP-BRD 5.4.7 PlantSupervisor', p_process => 'SOE', p_action => 'REJECT', p_next => 'GP Reception Team', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('COMMERCIAL', NULL, '{Approved by BU}', 'GP-BRD 5.4.7 Commercial', p_action => 'APPROVE', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing', p_notes => 'GP-Q37');
PERFORM pg_temp.wf_add('COMMERCIAL', NULL, '{Rejected}', 'GP-BRD 5.4.7 Commercial', p_action => 'REJECT', p_next => 'GP Reception Team', p_stage => 'Rejected', p_guards => '{REJECT_REASON}', p_notes => 'GP-Q37');
PERFORM pg_temp.wf_add('BU_EMPLOYEE_APPROVER', 'Pending for Approval', '{Pre-Matching}', 'GP-BRD 5.4.7 BU Employee Approver', p_process => 'GLUCOVIL', p_action => 'APPROVE', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('BU_EMPLOYEE_APPROVER', 'Pending for Approval', '{Pending}', 'GP-BRD 5.4.7 BU Employee Approver', p_process => 'GLUCOVIL', p_action => 'REJECT', p_next => 'GP Reception Team', p_stage => 'Pending');
PERFORM pg_temp.wf_add('BU_APPROVER', 'Received', '{Pre-Matching}', 'GP-BRD 5.4.7 BU Approver', p_process => 'PROVIMI', p_action => 'APPROVE', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('BU_APPROVER', 'Received', '{Rejected}', 'GP-BRD 5.4.7 BU Approver', p_process => 'PROVIMI', p_action => 'REJECT', p_next => 'GP Reception Team', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');

-- CBS PO Entry
PERFORM pg_temp.wf_add('CBS_PO_ENTRY', NULL, '{PO Ready to Charge,Charged PO}', 'GP-BRD 5.4.7 CBS PO Entry', p_notes => 'Status only');
PERFORM pg_temp.wf_add('CBS_PO_ENTRY', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 CBS PO Entry', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing', p_guards => '{ALL_POS_APPROVED}');
PERFORM pg_temp.wf_add('CBS_PO_ENTRY', NULL, '{Pending}', 'GP-BRD 5.4.7 CBS PO Entry', p_stage => 'Pending', p_guards => '{PENDING_REASON}');
PERFORM pg_temp.wf_add('CBS_PO_ENTRY', NULL, '{Rejected}', 'GP-BRD 5.4.7 CBS PO Entry', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('CBS_PO_ENTRY', NULL, '{Pending}', 'GP-BRD 5.4.7 CBS PO Entry; 3.4.6', p_action => 'PREVIOUS_TEAM', p_next => 'GP Reception Team', p_stage => 'None');

-- Processing
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Pre-Matching,VIP Control,Invoice Ready to Match,Aprobaciones FTS}', 'GP-BRD 5.4.7 Processing', p_stage => 'Pending for Invoice Processing');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Error AFIP}', 'GP-BRD 5.4.7 Processing', p_stage => 'Error AFIP');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Aprobacion vouchers}', 'GP-BRD 5.4.7 Processing', p_process => 'CENTRAL-ELEVATOR', p_stage => 'Pending for Invoice Processing', p_notes => 'No PO');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Re-Send,Approval In JDE}', 'GP-BRD 5.4.7 Processing', p_process => p, p_next => 'GP CBS Approver Team', p_guards => '{VIP_CONTROL_DONE}')
FROM unnest(ARRAY['JDE', 'PO-ENTRY']) p;
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Manual AFIP}', 'GP-BRD 5.4.7 Processing', p_process => p, p_next => 'GP CBS Approver Team', p_stage => 'Manual AFIP', p_guards => '{VIP_CONTROL_DONE}')
FROM unnest(ARRAY['GLUCOVIL', 'PROVIMI']) p;
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Processed}', 'GP-BRD 5.4.7 Processing', p_next => 'GP Scanning Team', p_stage => 'Processed', p_guards => '{VIP_CONTROL_DONE}', p_notes => 'Glucovil / Provimi Re-Send also ends here');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Withholding Confirmation}', 'GP-BRD 5.4.7 Processing', p_process => p, p_next => 'GP Tax Team', p_stage => 'Withholding Confirmation')
FROM unnest(ARRAY['JDE', 'PO-ENTRY']) p;
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Pending for Approval}', 'GP-BRD 5.4.7 Processing; 5.6', p_process => 'GLUCOVIL', p_next => 'GP BU Employee Approver', p_stage => 'Pending for BU Employee Approval');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Pending}', 'GP-BRD 5.4.7 Processing', p_stage => 'Pending', p_guards => '{PENDING_REASON}', p_notes => 'Routing by the pending matrix is phase 2');
PERFORM pg_temp.wf_add('PROCESSING', NULL, '{Rejected}', 'GP-BRD 5.4.7 Processing', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('PROCESSING', 'Withholding Confirmed', '{Processed}', 'GP-BRD 5.4.7 Processing (after Withholding Confirmed only Processed)', p_next => 'GP Scanning Team', p_stage => 'Processed', p_guards => '{VIP_CONTROL_DONE}');

-- Tax
PERFORM pg_temp.wf_add('TAX', 'Withholding Confirmation', '{Withholding Confirmed}', 'GP-BRD 5.4.7 Tax', p_next => 'GP Processing Team', p_stage => 'Withholding Confirmed');

-- CBS Approver (GP-Q42)
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Re-Send,Approval In JDE}', 'GP-BRD 5.4.7 CBS Approver', p_process => p)
FROM unnest(ARRAY['JDE', 'PO-ENTRY']) p;
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Processed}', 'GP-BRD 5.4.7 CBS Approver', p_process => p, p_next => 'GP Scanning Team', p_stage => 'Processed')
FROM unnest(ARRAY['JDE', 'PO-ENTRY', 'GLUCOVIL']) p;
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Manual AFIP}', 'GP-BRD 5.4.7 CBS Approver', p_process => p, p_stage => 'Manual AFIP')
FROM unnest(ARRAY['GLUCOVIL', 'PROVIMI']) p;
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Waiting for Scanning}', 'GP-BRD 5.4.7 CBS Approver', p_process => 'PROVIMI', p_next => 'GP Scanning Team', p_stage => 'Waiting for Scanning');
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Processed}', 'GP-BRD 5.4.7 CBS Approver (stays)', p_process => 'PROVIMI', p_stage => 'Processed');
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Pending}', 'GP-BRD 5.4.7 CBS Approver', p_stage => 'Pending', p_guards => '{PENDING_REASON}');
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Rejected}', 'GP-BRD 5.4.7 CBS Approver', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('CBS_APPROVER', NULL, '{Pending}', 'GP-BRD 5.4.7 CBS Approver; 3.4.6', p_action => 'PREVIOUS_TEAM', p_next => 'GP Processing Team', p_stage => 'Pending');

-- BU Exception / CBS Exception (own branch plants / centers: not modelled, see continuity file)
PERFORM pg_temp.wf_add(x.r, 'Pending', '{Pre-Matching}', 'GP-BRD 5.4.7 ' || x.n, p_process => p, p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing')
FROM (VALUES ('BU_EXCEPTION', 'BU Exception'), ('CBS_EXCEPTION', 'CBS Exception')) x (r, n)
CROSS JOIN unnest(ARRAY['JDE', 'PO-ENTRY', 'GLUCOVIL', 'PROVIMI']) p;
PERFORM pg_temp.wf_add(x.r, 'Pending', '{Pending}', 'GP-BRD 5.4.7 ' || x.n || ' (re-routed)', p_process => p, p_stage => 'Pending', p_guards => '{PENDING_REASON}')
FROM (VALUES ('BU_EXCEPTION', 'BU Exception'), ('CBS_EXCEPTION', 'CBS Exception')) x (r, n)
CROSS JOIN unnest(ARRAY['JDE', 'PO-ENTRY', 'GLUCOVIL', 'PROVIMI']) p;
PERFORM pg_temp.wf_add('CBS_EXCEPTION', 'Pending', '{Rejected}', 'GP-BRD 5.4.7 CBS Exception', p_process => p, p_stage => 'Rejected', p_guards => '{REJECT_REASON}')
FROM unnest(ARRAY['JDE', 'PO-ENTRY', 'GLUCOVIL', 'PROVIMI']) p;

-- Scanning (status not editable on BOT Scanning: only Previous Team there)
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Processed}', 'GP-BRD 5.4.7 Scanning', p_stage => 'Processed');
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Converted}', 'GP-BRD 5.4.7 Scanning', p_stage => 'Converted');
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Waiting for Scanning}', 'GP-BRD 5.4.7 Scanning', p_process => 'PROVIMI', p_stage => 'Waiting for Scanning');
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Pending}', 'GP-BRD 5.4.7 Scanning', p_stage => 'Pending', p_guards => '{PENDING_REASON}');
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Rejected}', 'GP-BRD 5.4.7 Scanning', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('SCANNING', NULL, '{Pending}', 'GP-BRD 5.4.7 Scanning; 3.4.6', p_action => 'PREVIOUS_TEAM', p_next => 'GP Processing Team', p_stage => 'Pending');
PERFORM pg_temp.wf_add('SCANNING', 'BOT Scanning', '{Pending}', 'GP-BRD 5.4.7 Scanning (from BOT Scanning); 3.4.6', p_action => 'PREVIOUS_TEAM', p_next => 'GP Reception Team', p_stage => 'None');

-- Associator (Central Elevator)
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Pre-Matching}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_next => 'GP Processing Team', p_stage => 'Pending for Invoice Processing', p_notes => 'BRD option "Associated" sets Pre-Matching and sends to Processing');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Payment without association}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_stage => 'Payment without association');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Payed}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_next => 'GP Payer Team', p_stage => 'Payed');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Converted}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_stage => 'Converted');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Pending}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_stage => 'Pending', p_guards => '{PENDING_REASON}');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Rejected}', 'GP-BRD 5.4.7 Associator', p_process => 'CENTRAL-ELEVATOR', p_stage => 'Rejected', p_guards => '{REJECT_REASON}');
PERFORM pg_temp.wf_add('ASSOCIATOR', NULL, '{Pending}', 'GP-BRD 5.4.7 Associator; 5.6 (GP-Q49)', p_process => 'CENTRAL-ELEVATOR', p_action => 'PREVIOUS_TEAM', p_next => 'GP Processing Team', p_stage => 'Pending');

-- Payer (Central Elevator); Payed not allowed from Payment without association
PERFORM pg_temp.wf_add('PAYER', x.f, ARRAY['X1 a liberar', 'Facturas a pagar', 'Associated', 'Paid Pending of association'], 'GP-BRD 5.4.7 Payer', p_process => 'CENTRAL-ELEVATOR')
FROM (VALUES (NULL::text), ('Payment without association')) x (f);
PERFORM pg_temp.wf_add('PAYER', NULL, '{Payed}', 'GP-BRD 5.4.7 Payer', p_process => 'CENTRAL-ELEVATOR');
PERFORM pg_temp.wf_add('PAYER', x.f, '{Pending}', 'GP-BRD 5.4.7 Payer', p_process => 'CENTRAL-ELEVATOR', p_guards => '{PENDING_REASON}')
FROM (VALUES (NULL::text), ('Payment without association')) x (f);
PERFORM pg_temp.wf_add('PAYER', x.f, '{Rejected}', 'GP-BRD 5.4.7 Payer', p_process => 'CENTRAL-ELEVATOR', p_guards => '{REJECT_REASON}')
FROM (VALUES (NULL::text), ('Payment without association')) x (f);
PERFORM pg_temp.wf_add('PAYER', x.f, '{Pending}', 'GP-BRD 5.4.7 Payer; 3.4.6 (with PO)', p_process => 'CENTRAL-ELEVATOR', p_action => 'PREVIOUS_TEAM', p_next => 'GP Associator Team', p_guards => '{HAS_PO}')
FROM (VALUES (NULL::text), ('Payment without association')) x (f);
PERFORM pg_temp.wf_add('PAYER', x.f, '{Pending}', 'GP-BRD 5.4.7 Payer; 3.4.6 (no PO)', p_process => 'CENTRAL-ELEVATOR', p_action => 'PREVIOUS_TEAM', p_next => 'GP Processing Team', p_guards => '{NO_PO}')
FROM (VALUES (NULL::text), ('Payment without association')) x (f);

-- Common GP effects
-- Stage: where the BRD gives none, a status with a stage of the same name sets it (5.6), Previous Team sets Pending
UPDATE wf_ref SET to_stage = 'Pending' WHERE to_stage IS NULL AND action = 'PREVIOUS_TEAM';
UPDATE wf_ref r SET to_stage = r.to_status
WHERE r.to_stage IS NULL AND r.to_status IN ('Re-Send', 'Approval In JDE', 'X1 a liberar', 'Facturas a pagar', 'Associated',
                                             'Paid Pending of association', 'Payed', 'Pending', 'Rejected');
-- A team acts only on invoices it owns; moving to another team clears the assigned user
UPDATE wf_ref SET owner_team = '=team' WHERE role NOT IN ('SUPER_USER', 'ASSIGNED_USER', 'SYSTEM');
UPDATE wf_ref SET clears = '{ASSIGNED_USER}' WHERE next_team IS NOT NULL;

END $$;

\set wf_app GP
\ir _reference_load.sql
