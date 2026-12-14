-- =====================================================================
-- Workflow reference data: SJO (application code sjo). Insert-only, re-runnable.
-- Sources: SJO BRD v1.1-c 5.3 (teams and roles, table T9) and 5.4.7 (status changes by team, table T18).
-- Codes and team names follow the sandbox picklists (SJO_Estado__c, SJO_Team__c) and queue labels (vdi-readback/teams-queues.csv).
-- 'Sent to VIM' is from the BRD only (not in the sandbox picklist).
-- Rows that could not be mapped (Sent to VIM routing, ERP upload, Pending Additional Approval, ...) are listed in
-- shared/project-details/database-2-continuity.md. No Salesforce ids, queue developer names or e-mail addresses.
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
    S   CONSTANT text := 'SJO-BRD v1.1-c 5.4.7 ';
    r   text;
BEGIN
    PERFORM pg_temp.wf_status(ARRAY['None', 'Indexing', 'Indexing BU', PC, PA, FOC, FOA, PAA, PV, 'Sent to VIM', PE, EX, 'Completed', 'Rejected']);
    -- Display names from the BRD for the two sandbox codes
    UPDATE latam_v3.app_statuses SET name = 'Pending Financial Order Creation' WHERE code = FOC AND name = code
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses x WHERE lower(x.name) = 'pending financial order creation');
    UPDATE latam_v3.app_statuses SET name = 'Pending Financial Order Approval' WHERE code = FOA AND name = code
      AND NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses x WHERE lower(x.name) = 'pending financial order approval');


    PERFORM pg_temp.wf_teams('sjo',
        ARRAY['SJO Indexing Team', 'SJO Indexing BU Team', 'SJO Requisition Team', 'SJO VIP Team', 'SJO Exception Team', 'SJO Super User'],
        ARRAY['WORK', 'WORK', 'WORK', 'WORK', 'EXCEPTION', 'SUPER_USER']);

    PERFORM pg_temp.wf_processes('sjo', ARRAY['PO', 'DIRECT-VOUCHER', 'FINANCIAL-ORDER'],
                                        ARRAY['PO', 'Direct Voucher', 'Financial Order']);

    PERFORM pg_temp.wf_states('sjo', 'STATUS',
        ARRAY['Indexing', 'Indexing BU', PC, PA, FOC, FOA, PAA, PV, 'Sent to VIM', PE, EX, 'Completed', 'Rejected', 'None'],
        ARRAY['SJO Indexing Team', 'SJO Indexing BU Team', NULL, NULL, 'SJO Requisition Team', 'SJO Requisition Team',
              'SJO Requisition Team', 'SJO VIP Team', NULL, NULL, 'SJO Exception Team', NULL, NULL, 'SJO Indexing Team'],
        p_initial => ARRAY['Indexing'], p_closed => ARRAY['Completed', 'Rejected']);

    PERFORM pg_temp.wf_roles('sjo', ARRAY[
        ['BU_USER',       'Usuario de la BU', 'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '10',  ''],
        ['SUPER_USER',    'Super User',       'SUPER_USER', 'SJO Super User',   '',                 '20',  ''],
        ['CODING_USER',   'Coding User',      'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '30',  ''],
        ['APPROVAL_USER', 'Approval User',    'ASSIGNEE',   '',                 'INVOICE_ASSIGNEE', '40',  ''],
        ['ASSIGNED_USER', 'Assign To user',   'ASSIGNEE',   '',                 'ASSIGNED_USER',    '45',  ''],
        ['INDEXING',      'Indexing Team',    'TEAM',       'SJO Indexing Team', '',                 '50',  ''],
        ['INDEXING_BU',   'Indexing BU Team', 'TEAM',       'SJO Indexing BU Team', '',                 '50',  ''],
        ['REQUISITION',   'Requisition Team', 'TEAM',       'SJO Requisition Team', '',                 '50',  ''],
        ['VIP',           'VIP Team',         'TEAM',       'SJO VIP Team', '',                 '50',  ''],
        ['EXCEPTION',     'Exception Team',   'TEAM',       'SJO Exception Team', '',                 '50',  ''],
        ['SYSTEM',        'ERP upload',       'SYSTEM',     '',                 '',                 '999', '']]);

    -- Indexing Team (r1) and Indexing BU Team (r2: as the Indexing Team, plus Indexing; OnBase invoices)
    FOREACH r IN ARRAY ARRAY['INDEXING', 'INDEXING_BU'] LOOP
        PERFORM pg_temp.wf_add(r, CASE r WHEN 'INDEXING' THEN 'Indexing' ELSE 'Indexing BU' END, ARRAY[PV],
                               S || CASE r WHEN 'INDEXING' THEN 'T18.r1' ELSE 'T18.r2' END, p_process => x.p, p_path => x.path)
        FROM (VALUES ('PO', NULL), ('DIRECT-VOUCHER', 'TURN_DOWN'), ('FINANCIAL-ORDER', 'TURN_DOWN')) x (p, path);
        PERFORM pg_temp.wf_add(r, CASE r WHEN 'INDEXING' THEN 'Indexing' ELSE 'Indexing BU' END, ARRAY[PC],
                               S || CASE r WHEN 'INDEXING' THEN 'T18.r1' ELSE 'T18.r2' END, p_process => p, p_path => 'NORMAL')
        FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
        PERFORM pg_temp.wf_add(r, CASE r WHEN 'INDEXING' THEN 'Indexing' ELSE 'Indexing BU' END, ARRAY[FOC, FOA],
                               S || CASE r WHEN 'INDEXING' THEN 'T18.r1' ELSE 'T18.r2' END, p_process => 'FINANCIAL-ORDER', p_path => 'TURN_DOWN');
        PERFORM pg_temp.wf_add(r, CASE r WHEN 'INDEXING' THEN 'Indexing' ELSE 'Indexing BU' END, ARRAY[EX],
                               S || CASE r WHEN 'INDEXING' THEN 'T18.r1' ELSE 'T18.r2' END);
        PERFORM pg_temp.wf_add(r, CASE r WHEN 'INDEXING' THEN 'Indexing' ELSE 'Indexing BU' END, ARRAY['Rejected'],
                               S || CASE r WHEN 'INDEXING' THEN 'T18.r1' ELSE 'T18.r2' END, p_process => p,
                               p_notes => 'Rejecting a PO invoice is to be confirmed (5.4.5)')
        FROM unnest(ARRAY['DIRECT-VOUCHER', 'FINANCIAL-ORDER']) p;
    END LOOP;
    -- Pending Exception: Indexing Team only on the Normal path; Indexing BU Team also on Turn Down
    PERFORM pg_temp.wf_add('INDEXING', 'Indexing', ARRAY[PE], S || 'T18.r1', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('INDEXING_BU', 'Indexing BU', ARRAY[PE], S || 'T18.r2');
    PERFORM pg_temp.wf_add('INDEXING_BU', 'Indexing BU', ARRAY['Indexing'], S || 'T18.r2 (passes to the Indexing Team)');

    -- Coding User (r3, assigned user only)
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PA], S || 'T18.r3', p_process => 'DIRECT-VOUCHER', p_guards => '{CODING_COMPLETE,NOT_SKIP_APPROVAL}');
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PV], S || 'T18.r3 (Skip Approval)', p_process => 'DIRECT-VOUCHER', p_guards => '{CODING_COMPLETE,SKIP_APPROVAL}');
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[FOC], S || 'T18.r3', p_process => 'FINANCIAL-ORDER', p_guards => '{CODING_COMPLETE}');
    PERFORM pg_temp.wf_add('CODING_USER', PC, ARRAY[PE, EX], S || 'T18.r3');

    -- Approval User (r4)
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PV], S || 'T18.r4 (approve)', p_action => 'APPROVE');
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PC], S || 'T18.r4 (return with a reason)', p_action => 'RETURN', p_guards => '{COMMENT}');
    PERFORM pg_temp.wf_add('APPROVAL_USER', PA, ARRAY[PE, EX], S || 'T18.r4');

    -- Requisition Team (r5)
    PERFORM pg_temp.wf_add('REQUISITION', FOC, ARRAY[FOA, PAA, PE, EX], S || 'T18.r5');
    PERFORM pg_temp.wf_add('REQUISITION', FOC, ARRAY[PC], S || 'T18.r5 (return; Turn Down to be confirmed)', p_path => 'NORMAL');

    -- VIP Team (r8) and Exception Team (r10); Pending Exception not on Turn Down paths
    PERFORM pg_temp.wf_add('VIP', PV, ARRAY['Completed', EX, 'Rejected'], S || 'T18.r8');
    PERFORM pg_temp.wf_add('VIP', PV, ARRAY[PE], S || 'T18.r8', p_path => 'NORMAL');
    PERFORM pg_temp.wf_add('BU_USER', PE, ARRAY[EX], S || 'T18.r9');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[PV, 'Completed', 'Rejected'], S || 'T18.r10');
    PERFORM pg_temp.wf_add('EXCEPTION', EX, ARRAY[PE], S || 'T18.r10', p_path => 'NORMAL');

    -- Super User (r11): any status to any status (reopening Completed / Rejected to be confirmed, 3.4.4)
    PERFORM pg_temp.wf_add('SUPER_USER', NULL,
        ARRAY['Indexing', 'Indexing BU', PC, PA, FOC, FOA, PAA, PV, 'Sent to VIM', PE, EX, 'Completed', 'Rejected'], S || 'T18.r11');

    -- Common effects
    UPDATE wf_ref SET guards = array_append(guards, 'DOCUMENT_NUMBER') WHERE to_status = 'Completed';
    UPDATE wf_ref SET next_team = '=default' WHERE to_status IS DISTINCT FROM from_status AND action <> 'SYSTEM';
    UPDATE wf_ref SET assignee = CASE to_status WHEN PC THEN 'CODING_USER' WHEN PA THEN 'APPROVAL_USER' WHEN PE THEN 'BU_USER' END
    WHERE to_status IN (PC, PA, PE) AND to_status IS DISTINCT FROM from_status;
END $$;

\set wf_app sjo
\ir _reference_load.sql
