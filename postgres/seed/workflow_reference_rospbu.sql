-- =====================================================================
-- Workflow reference data: ROSPBU (application code rospbu). Insert-only, re-runnable.
-- Sources: ROSPBU BRD v1.0 5.3 (teams and roles), 5.4.7 (status changes by team), 3.4.4 (status details).
-- Codes and team names follow the sandbox picklists (shared/project-details/picklists: ROSPBU_Estado__c, ROSPBU_Team__c)
-- and queue labels (vdi-readback/teams-queues.csv).
-- Paraguay lists (3.6) are not seeded (ROSPBU-Q52 / Q53; no record-type column): see the continuity file.
-- No Salesforce ids, queue developer names or e-mail addresses.
-- =====================================================================
\ir _reference_helpers.sql

DO $$
DECLARE
    PC  CONSTANT text := 'Pending Coding';
    PA  CONSTANT text := 'Pending Approval';
    FOC CONSTANT text := 'Pending OF Creation';      -- sandbox picklist value (label: Pending Financial Order Creation)
    FOA CONSTANT text := 'Pending OF Approval';      -- sandbox picklist value (label: Pending Financial Order Approval)
    PAA CONSTANT text := 'Pending Additional Approval';
    PV  CONSTANT text := 'Pending VIP';
    PE  CONSTANT text := 'Pending Exception';
    EX  CONSTANT text := 'Exception';
    S   CONSTANT text := 'ROSPBU-BRD 5.4.7 ';
BEGIN
    PERFORM pg_temp.wf_status(ARRAY['None', 'Indexing', PC, PA, FOC, FOA, PAA, PV, PE, EX, 'Completed', 'Rejected']);
    -- Remaining sandbox Estado values (Indexing BU and the Paraguay flow, 3.6): statuses only, no transitions yet (ROSPBU-Q52 / Q53)
    PERFORM pg_temp.wf_status(ARRAY['Indexing BU', 'Received', 'Charged PO', 'VIP Control', 'Processed', 'Rechazado', 'Pending', 'Pendiente Asociación', 'Facturas a pagar', 'Pendiente AR', 'Paid pending of asociation', 'Payed', 'Aprobacion FTS']);
    -- Display names from the BRD for the two sandbox codes
    UPDATE latam_v3.app_statuses SET name = 'Pending Financial Order Creation' WHERE code = FOC AND name = code
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses x WHERE lower(x.name) = 'pending financial order creation');
    UPDATE latam_v3.app_statuses SET name = 'Pending Financial Order Approval' WHERE code = FOA AND name = code
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses x WHERE lower(x.name) = 'pending financial order approval');


    PERFORM pg_temp.wf_teams('rospbu',
        ARRAY['ROSPBU Indexing Team', 'ROSPBU Requisition Team', 'ROSPBU VIP Team', 'ROSPBU Exception Team', 'ROSPBU Super User'],
        ARRAY['WORK', 'WORK', 'WORK', 'EXCEPTION', 'SUPER_USER']);

    PERFORM pg_temp.wf_processes('rospbu', ARRAY['PO', 'DIRECT-VOUCHER', 'FINANCIAL-ORDER'],
                                           ARRAY['PO', 'Direct Voucher', 'Financial Order']);

    PERFORM pg_temp.wf_states('rospbu', 'STATUS',
        ARRAY['None', 'Indexing', PC, PA, FOC, FOA, PAA, PV, PE, EX, 'Completed', 'Rejected']
              || ARRAY['Indexing BU', 'Received', 'Charged PO', 'VIP Control', 'Processed', 'Rechazado', 'Pending', 'Pendiente Asociación', 'Facturas a pagar', 'Pendiente AR', 'Paid pending of asociation', 'Payed', 'Aprobacion FTS'],
        ARRAY['ROSPBU Indexing Team', 'ROSPBU Indexing Team', NULL, NULL, 'ROSPBU Requisition Team', 'ROSPBU Requisition Team',
              'ROSPBU Requisition Team', 'ROSPBU VIP Team', NULL, 'ROSPBU Exception Team', NULL, NULL],
        p_initial => ARRAY['Indexing'], p_closed => ARRAY['Completed', 'Rejected', 'Rechazado', 'Payed']);

    -- Precedence: Usuario de la BU first (5.4.7), then Super User, assignees, teams; any other user last
    PERFORM pg_temp.wf_roles('rospbu', ARRAY[
        ['BU_USER',       'Usuario de la BU', 'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '10',  ''],
        ['SUPER_USER',    'Super User',       'SUPER_USER', 'ROSPBU Super User', '',                 '20',  ''],
        ['CODING_USER',   'Coding User',      'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '30',  ''],
        ['APPROVAL_USER', 'Approval User',    'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '40',  ''],
        ['ASSIGNED_USER', 'Assign To user',   'ASSIGNEE',   '',                 'ASSIGNED_USER',    '45',  ''],
        ['INDEXING',      'Indexing Team',    'TEAM',       'ROSPBU Indexing Team', '',                 '50',  ''],
        ['REQUISITION',   'Requisition Team', 'TEAM',       'ROSPBU Requisition Team', '',                 '50',  ''],
        ['VIP',           'VIP Team',         'TEAM',       'ROSPBU VIP Team', '',                 '50',  ''],
        ['EXCEPTION',     'Exception Team',   'TEAM',       'ROSPBU Exception Team', '',                 '50',  ''],
        ['ANY_USER',      'Any other user',   'ANY_USER',   '',                 '',                 '900', ''],
        ['SYSTEM',        'ERP upload',       'SYSTEM',     '',                 '',                 '999', '']]);

    -- Indexing Team (from Indexing)
    PERFORM pg_temp.wf_add('INDEXING', 'Indexing', ARRAY['None', 'Indexing', PV, PE, EX, 'Rejected'], S || 'Indexing PO', p_process => 'PO');
    PERFORM pg_temp.wf_add('INDEXING', 'Indexing', ARRAY['None', 'Indexing', PV, EX, 'Rejected'], S || 'Indexing DV Turn Down', p_process => 'DIRECT-VOUCHER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('INDEXING', 'Indexing', ARRAY['None', 'Indexing', PV, FOC, FOA, EX, 'Rejected'], S || 'Indexing FO Turn Down', p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('INDEXING', 'Indexing', ARRAY['None', 'Indexing', PC, PE, EX, 'Rejected'], S || 'Indexing DV/FO Normal', p_process => p, p_path => 'NORMAL')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;

    -- Coding User (assigned user only; Normal path)
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PC, PE, EX], S || 'Coding User', p_process => p, p_path => 'NORMAL')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PA], S || 'Coding User; 3.4.4 BR-045', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL', p_guards => '{CODING_COMPLETE,NOT_SKIP_APPROVAL}');
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PV], S || 'Coding User; 3.4.4 BR-045 (Skip Approval)', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL', p_guards => '{CODING_COMPLETE,SKIP_APPROVAL}');
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[FOC], S || 'Coding User; 3.4.4 BR-045', p_process => 'FINANCIAL-ORDER', p_path => 'NORMAL', p_guards => '{CODING_COMPLETE}');

    -- Approval User (assigned user only; Direct Voucher only)
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PA, PE, EX], S || 'Approval User', p_process => 'DIRECT-VOUCHER');
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PV], S || 'Approval User; 3.4.4 BR-047', p_process => 'DIRECT-VOUCHER', p_action => 'APPROVE', p_guards => '{COMMENT}');
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PC], S || 'Approval User; 3.4.4 BR-047', p_process => 'DIRECT-VOUCHER', p_action => 'RETURN', p_guards => '{COMMENT}');

    -- Requisition Team (Financial Order only)
    PERFORM pg_temp.wf_add('REQUISITION', FOC, ARRAY[FOC, FOA, PAA, 'Indexing', 'Rejected', EX], S || 'Requisition Turn Down', p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('REQUISITION', FOC, ARRAY[FOC, FOA, PAA, 'Indexing', 'Rejected', EX, PC, PE], S || 'Requisition Normal', p_process => 'FINANCIAL-ORDER', p_path => 'NORMAL');

    -- ERP requisition upload (3.3.4): system moves, run by the upload (phase 2)
    PERFORM pg_temp.wf_add('SYSTEM', f, ARRAY[FOA, PAA, FOC, PV], S || 'ERP requisition upload', p_action => 'SYSTEM')
    FROM unnest(ARRAY[FOA, PAA]) f;

    -- VIP Team (Completed needs the N° de documento)
    PERFORM pg_temp.wf_add('VIP', PV, ARRAY[PV, PE, EX, 'Rejected', 'Completed'], S || 'VIP PO', p_process => 'PO');
    PERFORM pg_temp.wf_add('VIP', PV, ARRAY[PV, EX, 'Rejected', 'Completed'], S || 'VIP DV/FO Turn Down', p_process => p, p_path => 'TURN_DOWN')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    PERFORM pg_temp.wf_add('VIP', PV, ARRAY[PC, PV, PE, EX, 'Rejected', 'Completed'], S || 'VIP DV/FO Normal', p_process => p, p_path => 'NORMAL')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;

    -- Usuario de la BU (assigned user only)
    PERFORM pg_temp.wf_add('BU_USER', PE, ARRAY[PE, EX], S || 'Usuario de la BU');

    -- Exception Team
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[PV, PE, EX, 'Rejected', 'Completed'], S || 'Exception PO', p_process => 'PO');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[EX, PV, 'Rejected', 'Completed'], S || 'Exception DV Turn Down', p_process => 'DIRECT-VOUCHER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[EX, PV, FOC, FOA, 'Rejected', 'Completed'], S || 'Exception FO Turn Down', p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[PE, PC, EX, PV, 'Rejected', 'Completed'], S || 'Exception DV Normal', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[PV, PE, EX, FOC, FOA, PC, 'Rejected', 'Completed'], S || 'Exception FO Normal', p_process => 'FINANCIAL-ORDER', p_path => 'NORMAL');

    -- Super User
    -- From Indexing: the Indexing Team lists. Turn Down: status and team must both match; Normal: status or team (ROSPBU-Q40; only the status match is modelled)
    PERFORM pg_temp.wf_add('SUPER_USER', 'Indexing', ARRAY['None', 'Indexing', PV, PE, EX, 'Rejected'], S || 'Super User Indexing PO', p_process => 'PO');
    PERFORM pg_temp.wf_add('SUPER_USER', 'Indexing', ARRAY['None', 'Indexing', PV, EX, 'Rejected'], S || 'Super User Indexing DV Turn Down', p_process => 'DIRECT-VOUCHER', p_path => 'TURN_DOWN', p_owner => 'ROSPBU Indexing Team');
    PERFORM pg_temp.wf_add('SUPER_USER', 'Indexing', ARRAY['None', 'Indexing', PV, FOC, FOA, EX, 'Rejected'], S || 'Super User Indexing FO Turn Down', p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN', p_owner => 'ROSPBU Indexing Team');
    PERFORM pg_temp.wf_add('SUPER_USER', 'Indexing', ARRAY['None', 'Indexing', PC, PE, EX, 'Rejected'], S || 'Super User Indexing DV/FO Normal (ROSPBU-Q40)', p_process => p, p_path => 'NORMAL')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    PERFORM pg_temp.wf_add('SUPER_USER', PC, ARRAY[PC, PA, PE, EX], S || 'Super User Pending Coding DV', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', PC, ARRAY[PC, FOC, PE, EX], S || 'Super User Pending Coding FO', p_process => 'FINANCIAL-ORDER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', PA, ARRAY[PV, PA, PE, EX], S || 'Super User Pending Approval', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', PA, ARRAY[PV], S || 'Super User Pending Approval (Approve)', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL', p_action => 'APPROVE', p_guards => '{COMMENT}');
    PERFORM pg_temp.wf_add('SUPER_USER', PA, ARRAY[PC], S || 'Super User Pending Approval (Return)', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL', p_action => 'RETURN', p_guards => '{COMMENT}');
    PERFORM pg_temp.wf_add('SUPER_USER', FOC, ARRAY[FOC, FOA, PAA, 'Indexing', 'Rejected', EX], S || 'Super User PFOC Turn Down', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('SUPER_USER', FOC, ARRAY[FOC, FOA, PAA, 'Indexing', PC, PE, 'Rejected', EX], S || 'Super User PFOC Normal', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', f, ARRAY[f], S || 'Super User (no options today, ROSPBU-Q37)', p_notes => 'Current status only; blocks the fallback list')
    FROM unnest(ARRAY[FOA, PAA]) f;
    PERFORM pg_temp.wf_add('SUPER_USER', PV, ARRAY[PV, PE, EX, 'Rejected', 'Completed'], S || 'Super User Pending VIP PO', p_process => 'PO');
    PERFORM pg_temp.wf_add('SUPER_USER', PV, ARRAY[PV, EX, 'Rejected', 'Completed'], S || 'Super User Pending VIP DV/FO Turn Down', p_process => p, p_path => 'TURN_DOWN')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    PERFORM pg_temp.wf_add('SUPER_USER', PV, ARRAY[PC, PV, PE, EX, 'Rejected', 'Completed'], S || 'Super User Pending VIP DV/FO Normal', p_process => p, p_path => 'NORMAL')
    FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    PERFORM pg_temp.wf_add('SUPER_USER', EX, ARRAY[PV, PE, EX, 'Rejected', 'Completed'], S || 'Super User Exception PO/DV Turn Down', p_process => p, p_path => 'TURN_DOWN')
    FROM unnest(ARRAY['PO', 'DIRECT-VOUCHER']) p;
    PERFORM pg_temp.wf_add('SUPER_USER', EX, ARRAY[EX, FOC, FOA, PV, 'Rejected', 'Completed'], S || 'Super User Exception FO Turn Down', p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN');
    PERFORM pg_temp.wf_add('SUPER_USER', EX, ARRAY[PV, PC, PE, EX, 'Rejected', 'Completed'], S || 'Super User Exception DV Normal', p_process => 'DIRECT-VOUCHER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', EX, ARRAY[PE, EX, FOC, FOA, PC, PV, 'Rejected', 'Completed'], S || 'Super User Exception FO Normal', p_process => 'FINANCIAL-ORDER', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', PE, ARRAY[PE, EX], S || 'Super User Pending Exception');
    -- Reopen (rules R0146 / R0152 / R0153): the -> Pending VIP rows get reopens_closed via migrations/rospbu_super_user_reopen.sql
    -- (H-OR-DB-003), the only exception to "closed is final"; Rejected -> Rejected / Completed -> Completed stay inert.
    PERFORM pg_temp.wf_add('SUPER_USER', 'Rejected', ARRAY[PV, 'Rejected'], S || 'Super User Rejected (reopen, ROSPBU-Q41)');
    PERFORM pg_temp.wf_add('SUPER_USER', 'Completed', ARRAY[PV, 'Completed'], S || 'Super User Completed (reopen, ROSPBU-Q41)');
    PERFORM pg_temp.wf_add('SUPER_USER', NULL, ARRAY['None', 'Indexing', PV, 'Rejected', PE, EX], S || 'Super User any other case (Normal)', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('SUPER_USER', NULL, ARRAY['None', 'Indexing', PV, 'Rejected', EX], S || 'Super User any other case (other)', p_path => 'TURN_DOWN');

    -- "Any other user -> Indexing" (5.4.7) is limited to team roles (H-OR-DB-002, decided by the user 2026-12-11): a member of the
    -- team that owns the invoice may send it back to Indexing when its own rows do not cover the status. Other users (e.g. a VIP
    -- member on an invoice owned by another team) get no option. The old ANY_USER row is deactivated by
    -- migrations/rospbu_any_user_indexing_off.sql on databases that loaded it.
    PERFORM pg_temp.wf_add('INDEXING',    NULL, ARRAY['Indexing'], S || 'Any other user (fallback list), owning team only', p_owner => 'ROSPBU Indexing Team');
    PERFORM pg_temp.wf_add('REQUISITION', NULL, ARRAY['Indexing'], S || 'Any other user (fallback list), owning team only', p_owner => 'ROSPBU Requisition Team');
    PERFORM pg_temp.wf_add('VIP',         NULL, ARRAY['Indexing'], S || 'Any other user (fallback list), owning team only', p_owner => 'ROSPBU VIP Team');
    PERFORM pg_temp.wf_add('EXCEPTION',   NULL, ARRAY['Indexing'], S || 'Any other user (fallback list), owning team only', p_owner => 'ROSPBU Exception Team');

    -- Common effects: Completed needs the document number; a move hands the invoice to the status's default team
    -- and needs the assignee the new status works with
    UPDATE wf_ref SET guards = array_append(guards, 'DOCUMENT_NUMBER') WHERE to_status = 'Completed' AND from_status IS DISTINCT FROM 'Completed';
    UPDATE wf_ref SET guards = array_append(guards, 'PO_COMPLETE') WHERE role IN ('INDEXING', 'SUPER_USER') AND from_status = 'Indexing' AND process = 'PO' AND to_status = PV;
    UPDATE wf_ref SET next_team = '=default' WHERE to_status IS DISTINCT FROM from_status AND action <> 'SYSTEM';
    UPDATE wf_ref SET assignee = CASE to_status WHEN PC THEN 'CODING_USER' WHEN PA THEN 'APPROVAL_USER' WHEN PE THEN 'BU_USER' END
    WHERE to_status IN (PC, PA, PE) AND to_status IS DISTINCT FROM from_status;
END $$;

\set wf_app rospbu
\ir _reference_load.sql
