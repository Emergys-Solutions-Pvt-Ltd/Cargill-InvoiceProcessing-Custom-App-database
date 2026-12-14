-- =====================================================================
-- "LATAM_V2".ufn_report_catalog - every field a report / invoice list view of a module can show, filter, sort or group on.
-- Request:  p_module_id (= application_master.app_id), p_report_type 'INVOICES' | 'INVOICE_HISTORY'
-- Response: field_key, label, data_type (text | number | date | datetime | boolean), group_name, sort_order, expr (SQL over
--           v = "LATAM_V2".vw_<bu>_invoice_summary and i = "LATAM_V2".<bu>_invoice)
-- 'invoice' group: the shared fields of the invoice summary view (same keys as before the move to LATAM_V2).
-- 'app' group: every business column of the BU's Salesforce invoice table, labelled with the Excel "Field Label"
--              ("LATAM_V2".ufn_field_label); system columns (Id, IsDeleted, SystemModstamp, app_* ...) are left out.
-- INVOICE_HISTORY: LATAM_V2 has no invoice audit log table yet, so no fields (ufn_report_build says "not implemented yet").
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_report_catalog(p_module_id uuid, p_report_type text)
 RETURNS TABLE(field_key text, label text, data_type text, group_name text, sort_order integer, expr text)
 LANGUAGE plpgsql
 STABLE
AS $function$
DECLARE
    v_schema text;
    v_bu     text;
    v_table  regclass;
    v_type   text := upper(coalesce(p_report_type, ''));
BEGIN
    SELECT "LATAM_V2".ufn_module_schema(a.app_code) INTO v_schema
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id AND a.is_active AND a.app_deleted_at IS NULL;
    v_bu := CASE v_schema WHEN 'gpp' THEN 'gp' ELSE v_schema END;
    v_table := to_regclass(format('%I.%I', 'LATAM_V2', v_bu || '_invoice'));
    IF v_schema IS NULL OR v_table IS NULL OR v_type <> 'INVOICES' THEN
        RETURN;
    END IF;

    RETURN QUERY
    WITH history (field_key, label, data_type, expr) AS (
        VALUES
            ('edit_date',      'Edit Date',     'datetime', 'h.created_at'),
            ('edited_by',      'Edited By',     'text',     'hu.name'),
            ('field_event',    'Field / Event', 'text',     'coalesce(initcap(replace(regexp_replace(c.chg->>''field'', ''_id$'', ''''), ''_'', '' '')), h.action)'),
            ('old_value',      'Old Value',     'text',     'c.chg->>''oldValue'''),
            ('new_value',      'New Value',     'text',     'c.chg->>''newValue'''),
            ('history_action', 'Action',        'text',     'h.action')
    ),
    shared (field_key, label, data_type, expr) AS (
        VALUES
            ('invoice_code',              'Invoice ID',            'text',     'v.invoice_code'),
            ('status',                    'Status',                'text',     'v.status'),
            ('reception_date',            'Reception Date',        'date',     'v.reception_date'),
            ('invoice_date',              'Invoice Date',          'date',     'v.invoice_date'),
            ('email_reception_date',      'Email Reception Date',  'datetime', 'v.email_reception_date'),
            ('invoice_expiry_date',       'Invoice Expiry Date',   'datetime', 'v.invoice_expiry_date'),
            ('expiry_days',               'Expiry Days',           'number',   'v.expiry_days'),
            ('vendor_name',               'Vendor Name',           'text',     'v.vendor_name'),
            ('cuit',                      'CUIT',                  'text',     'v.cuit'),
            ('country_station',           'Country Station',       'text',     'v.country_station'),
            ('invoice_1a',                '1a Invoice',            'text',     'v.invoice_1a'),
            ('invoice_2a',                '2a Invoice',            'text',     'v.invoice_2a'),
            ('first_invoice_number',      '1° Invoice Number',     'text',     'v.first_invoice_number'),
            ('second_invoice_number',     '2° Invoice Number',     'text',     'v.second_invoice_number'),
            ('currency_code',             'Currency',              'text',     'v.currency_code'),
            ('amount',                    'Amount',                'number',   'v.amount'),
            ('invoice_subtotal',          'Subtotal',              'number',   'v.invoice_subtotal'),
            ('invoice_subtotal_with_tax', 'Subtotal With Tax',     'number',   'v.invoice_subtotal_with_tax'),
            ('pre_settlement_number',     'Pre-Settlement Number', 'text',     'v.pre_settlement_number'),
            ('support_team',              'Support Team',          'boolean',  'v.support_team'),
            ('credit_note',               'Credit Note',           'boolean',  'v.credit_note'),
            ('process_name',              'Process',               'text',     'v.process_name'),
            ('team_name',                 'Stage',                 'text',     'v.team_name'),
            ('assigned_user_name',        'Assigned To',           'text',     'v.assigned_user_name'),
            ('origin_name',               'Origin',                'text',     'v.origin_name'),
            ('destination_name',          'Destination',           'text',     'v.destination_name'),
            ('claim_number',              'Claim Number',          'number',   'v.claim_number'),
            ('additional_info',           'Additional Info',       'text',     'v.additional_info'),
            ('filenet_id',                'FileNet ID',            'text',     'v.filenet_id'),
            ('is_manual',                 'Manual Invoice',        'boolean',  'v.is_manual'),
            ('created_by_name',           'Created By',            'text',     'v.created_by_name'),
            ('created_at',                'Created Date',          'datetime', 'i."CreatedDate"'),
            ('updated_by_name',           'Last Modified By',      'text',     'v.updated_by_name'),
            ('updated_at',                'Last Modified Date',    'datetime', 'i."LastModifiedDate"')
    ),
    -- table columns shown through the view (names / ids) or not useful in a report
    covered (col) AS (
        SELECT s.field_key FROM shared s
        UNION ALL
        SELECT unnest(ARRAY['Id', 'Name', 'OwnerId', 'IsDeleted', 'CreatedDate', 'CreatedById', 'LastModifiedDate',
                            'LastModifiedById', 'SystemModstamp', 'LastActivityDate', 'LastViewedDate', 'LastReferencedDate',
                            'app_created_by', 'app_created_at', 'app_deleted_by', 'app_deleted_at'])
    ),
    app_columns AS (
        SELECT a.attname::text AS col, t.typname::text AS typ, a.attnum
        FROM pg_attribute a JOIN pg_type t ON t.oid = a.atttypid
        WHERE a.attrelid = v_table AND a.attnum > 0 AND NOT a.attisdropped
          AND a.attname::text NOT IN (SELECT col FROM covered)
    )
    SELECT x.field_key, x.label, x.data_type, x.group_name, x.sort_order::integer, x.expr
    FROM (
        SELECT h.field_key, h.label, h.data_type, 'history' AS group_name, row_number() OVER () AS sort_order, h.expr
        FROM history h WHERE v_type = 'INVOICE_HISTORY'
        UNION ALL
        SELECT s.field_key, s.label, s.data_type, 'invoice', 100 + row_number() OVER (), s.expr
        FROM shared s
        UNION ALL
        SELECT ac.col,
               coalesce("LATAM_V2".ufn_field_label(v_bu || '_invoice', ac.col),
                        btrim(replace(regexp_replace(ac.col, '^(BMCRF|SJO|ROSPBU|BMC)_|__c$', '', 'g'), '_', ' '))),
               CASE WHEN ac.typ IN ('int2', 'int4', 'int8', 'numeric', 'float4', 'float8') THEN 'number'
                    WHEN ac.typ = 'date' THEN 'date'
                    WHEN ac.typ IN ('timestamptz', 'timestamp') THEN 'datetime'
                    WHEN ac.typ = 'bool' THEN 'boolean'
                    ELSE 'text' END,
               'app',
               1000 + ac.attnum,
               format('i.%I', ac.col)
        FROM app_columns ac
    ) x
    ORDER BY x.sort_order;
END;
$function$
;
