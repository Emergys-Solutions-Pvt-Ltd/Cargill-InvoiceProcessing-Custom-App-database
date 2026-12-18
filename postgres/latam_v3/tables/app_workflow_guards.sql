-- =====================================================================
-- latam_v3.app_workflow_guards - conditions a transition can require (guard_codes on latam_v3.app_workflow_transitions)
-- The value checked is p_payload ->> payload_key when the request carries that key, else the invoice
-- column column_name (read from to_jsonb(invoice); a missing column reads as NULL, so the guard fails).
--   check_kind TRUE (value is true), NOT_TRUE (absent or false), NOT_EMPTY, EMPTY, EQUALS (expected_value, case-insensitive)
-- The rows below are system data (inserted here, not in seed/seed.sql); admins may add more.
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_guards (
    id              uuid DEFAULT gen_random_uuid() CONSTRAINT pk_workflow_guards PRIMARY KEY,
    code            varchar(40)     NOT NULL CONSTRAINT uq_workflow_guards_code UNIQUE,
    name            varchar(150)    NOT NULL,                   -- shown in "Required before this change: <name>"
    description     varchar(500)    NULL,
    payload_key     varchar(63)     NULL,
    column_name     varchar(63)     NULL,
    check_kind      varchar(10)     NOT NULL
                    CONSTRAINT ck_workflow_guards_kind CHECK (check_kind IN ('TRUE', 'NOT_TRUE', 'NOT_EMPTY', 'EMPTY', 'EQUALS')),
    expected_value  varchar(100)    NULL,
    is_active       boolean         NOT NULL DEFAULT true,
    created_at      timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at      timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT ck_workflow_guards_source CHECK (payload_key IS NOT NULL OR column_name IS NOT NULL),
    CONSTRAINT ck_workflow_guards_expected CHECK ((check_kind = 'EQUALS') = (expected_value IS NOT NULL))
);

INSERT INTO latam_v3.app_workflow_guards (code, name, description, payload_key, column_name, check_kind, expected_value) VALUES
    ('CODING_COMPLETE',   'Coding Complete',            'Coding lines entered and Coding Complete ticked (ROSPBU-BR-045)', 'coding_complete',  'coding_complete',  'TRUE',      NULL),
    ('SKIP_APPROVAL',     'Skip Approval',              'Skip Approval ticked',                                           'skip_approval',    'skip_approval',    'TRUE',      NULL),
    ('NOT_SKIP_APPROVAL', 'Skip Approval not ticked',   'Skip Approval not ticked',                                       'skip_approval',    'skip_approval',    'NOT_TRUE',  NULL),
    ('VIP_CONTROL_DONE',  'VIP Control Done',           'GP: VIP Control Done (GP BRD 5.4.7, Processing)',                'vip_control_done', 'vip_control_done', 'TRUE',      NULL),
    ('DOCUMENT_NUMBER',   'N° de documento',            'Document number recorded before Completed',                     'numero_documento', 'numero_documento', 'NOT_EMPTY', NULL),
    ('ALL_POS_APPROVED',  'All POs approved',           'GP PO Entry: every PO number approved',                         'all_pos_approved', NULL,               'TRUE',      NULL),
    ('PO_COMPLETE',       'PO Complete',                'PO indexing completed (ROSPBU-BR-044)',                         'po_complete',      'po_complete',      'TRUE',      NULL),
    ('ORDER_TYPE_ON',     'Order Type ON',              'GP Central Elevator: Order Type ON',                            NULL,               'order_type',       'EQUALS',    'ON'),
    ('ORDER_TYPE_OP',     'Order Type OP',              'GP Central Elevator: Order Type OP',                            NULL,               'order_type',       'EQUALS',    'OP'),
    ('HAS_PO',            'PO number',                  'Invoice has a PO number',                                       NULL,               'po_number',        'NOT_EMPTY', NULL),
    ('NO_PO',             'No PO number',               'Invoice has no PO number',                                      NULL,               'po_number',        'EMPTY',     NULL),
    ('PENDING_REASON',    'Pending reason',             'A pending reason is given',                                     'pending_reason',   'pending_reason',   'NOT_EMPTY', NULL),
    ('REJECT_REASON',     'Reject reason',              'A reject reason is given',                                      'reject_reason',    'reject_reason',    'NOT_EMPTY', NULL),
    ('COMMENT',           'Comment',                    'A comment is given with the change',                            'comment',          NULL,               'NOT_EMPTY', NULL)
ON CONFLICT (code) DO NOTHING;

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
