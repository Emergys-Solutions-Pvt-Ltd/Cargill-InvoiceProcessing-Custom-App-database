-- =====================================================================
-- latam_v3.ufn_report_catalog - the fields a report of p_report_type can use in p_module_id's app
-- (report builder Fields panel, columns, filters, grouping, summaries, sort, time frame).
-- Report kinds: INVOICES, INVOICE_HISTORY, GP_PO_LINES, GP_PO_IMPUTATION (the last two: GP only).
--   history  INVOICE_HISTORY only: one row of latam_v3.app_invoice_audit_log per changed field (alias h, change c.chg, editor hu)
--   po       GP_PO_LINES only: latam_v3.gpp_po_numbers (alias p, creator pcu, editor puu); the invoice part is optional (left join)
--   imputation GP_PO_IMPUTATION only: latam_v3.gpp_po_imputations (alias m, creator mcu, editor muu); invoice part optional
--   invoice  every kind: <schema>.vw_invoice_summary (alias v) + created / updated dates of the invoice table (alias i);
--            standard fields: Record Id, Owner (name / alias), Created By / Last Modified By (name / alias), GP Stage
--   app      the app's own invoice columns (<schema>.<schema>_invoices, alias i) not already above, found from the
--            catalog, so a new column appears without a change here; reference ids show the referenced name
-- field_key values are stored in report definitions: they are stable, never rename one.
-- expr is SQL over those aliases, built only from catalog names (quote_ident): it is safe to put in dynamic SQL.
-- Every date / datetime field can be the time frame field. Returns no rows for a module without an invoice schema,
-- and for the PO kinds in an app other than GP. Used by: usp_report_field_list, ufn_report_build.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_report_catalog(p_module_id uuid, p_report_type text)
RETURNS TABLE (field_key text, label text, data_type text, group_name text, sort_order integer, expr text)
LANGUAGE plpgsql
STABLE
AS $$
DECLARE
    v_schema text;
    v_table  regclass;
    v_type   text := upper(coalesce(p_report_type, ''));
BEGIN
    SELECT a.db_schema INTO v_schema
    FROM latam_v3.app_modules m JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE m.id = p_module_id;
    v_table := to_regclass(format('latam_v3.%I', v_schema || '_invoices'));
    IF v_schema IS NULL OR v_table IS NULL
       OR v_type NOT IN ('INVOICES', 'INVOICE_HISTORY', 'GP_PO_LINES', 'GP_PO_IMPUTATION')
       OR (v_type IN ('GP_PO_LINES', 'GP_PO_IMPUTATION') AND v_schema <> 'gpp') THEN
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
            ('edited_by_alias','Edited By Alias','text',    'hu.username'),
            ('history_action', 'Action',        'text',     'h.action')
    ),
    po (field_key, label, data_type, expr) AS (
        VALUES
            ('po_record_id',        'PO Record Id',          'text',     'p.id::text'),
            ('po_number',           'PO Number',             'text',     'p.po_number'),
            ('po_count',            'PO Count',              'number',   'p.po_count'),
            ('po_status',           'PO Status',             'text',     'p.po_status'),
            ('po_number_branch_plant', 'PO Number + Branch Plant', 'text', 'p.po_number || coalesce(''-'' || i.branch_plant, '''')'),
            ('po_created_by_name',  'PO Created By',         'text',     'pcu.name'),
            ('po_created_by_alias', 'PO Created By Alias',   'text',     'pcu.username'),
            ('po_created_at',       'PO Created Date',       'datetime', 'p.created_at'),
            ('po_updated_by_name',  'PO Last Modified By',   'text',     'puu.name'),
            ('po_updated_by_alias', 'PO Last Modified By Alias', 'text', 'puu.username'),
            ('po_updated_at',       'PO Last Modified Date', 'datetime', 'p.updated_at')
    ),
    imputation (field_key, label, data_type, expr) AS (
        VALUES
            ('imp_record_id',        'Imputation Record Id',    'text',     'm.id::text'),
            ('imp_description',      'Description',             'text',     'm.description'),
            ('imp_asset_id',         'Asset Id',                'text',     'm.asset_id'),
            ('imp_amount',           'Amount (Importe)',        'number',   'm.amount'),
            ('imp_imputation',       'Imputation',              'text',     'm.imputation'),
            ('imp_lm_aux',           'LM Aux',                  'text',     'm.lm_aux'),
            ('imp_observations',     'Observations',            'text',     'm.observations'),
            ('imp_linked_invoices',  'Linked Invoices',         'text',     'm.linked_invoices'),
            ('imp_created_by_name',  'Imputation Created By',   'text',     'mcu.name'),
            ('imp_created_by_alias', 'Imputation Created By Alias', 'text', 'mcu.username'),
            ('imp_created_at',       'Imputation Created Date', 'datetime', 'm.created_at'),
            ('imp_updated_by_name',  'Imputation Last Modified By', 'text', 'muu.name'),
            ('imp_updated_by_alias', 'Imputation Last Modified By Alias', 'text', 'muu.username'),
            ('imp_updated_at',       'Imputation Last Modified Date', 'datetime', 'm.updated_at')
    ),
    shared (field_key, label, data_type, expr) AS (
        VALUES
            ('invoice_code',              'Invoice ID',            'text',     'v.invoice_code'),
            ('record_id',                 'Record Id',             'text',     'v.id::text'),
            ('status',                    'Status',                'text',     'v.status'),
            ('stage',                     'Stage',                 'text',     'v.stage'),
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
            ('team_name',                 'Owning Team',           'text',     'v.team_name'),
            ('assigned_user_name',        'Assigned To',           'text',     'v.assigned_user_name'),
            ('owner_name',                'Owner',                 'text',     'coalesce(v.assigned_user_name, v.team_name)'),
            ('owner_alias',               'Owner Alias',           'text',     '(SELECT u.username FROM latam_v3.app_auth_users u WHERE u.id = v.assigned_user_id)'),
            ('origin_name',               'Origin',                'text',     'v.origin_name'),
            ('destination_name',          'Destination',           'text',     'v.destination_name'),
            ('claim_number',              'Claim Number',          'number',   'v.claim_number'),
            ('additional_info',           'Additional Info',       'text',     'v.additional_info'),
            ('filenet_id',                'FileNet ID',            'text',     'v.filenet_id'),
            ('is_manual',                 'Manual Invoice',        'boolean',  'v.is_manual'),
            ('created_by_name',           'Created By',            'text',     'v.created_by_name'),
            ('created_by_alias',          'Created By Alias',      'text',     '(SELECT u.username FROM latam_v3.app_auth_users u WHERE u.id = v.created_by)'),
            ('created_at',                'Created Date',          'datetime', 'i.created_at'),
            ('updated_by_name',           'Last Modified By',      'text',     'v.updated_by_name'),
            ('updated_by_alias',          'Last Modified By Alias', 'text',    '(SELECT u.username FROM latam_v3.app_auth_users u WHERE u.id = v.updated_by)'),
            ('updated_at',                'Last Modified Date',    'datetime', 'i.updated_at')
    ),
    -- table columns shown through the view (names / ids) or not useful in a report
    covered (col) AS (
        SELECT s.field_key FROM shared s
        UNION ALL
        SELECT unnest(ARRAY['id', 'module_id', 'vendor_id', 'station_id', 'process_id', 'origin_city_id',
                            'destination_city_id', 'team_id', 'assigned_user_id', 'created_by', 'updated_by', 'row_version'])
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
        SELECT p.field_key, p.label, p.data_type, 'po', row_number() OVER (), p.expr
        FROM po p WHERE v_type = 'GP_PO_LINES'
        UNION ALL
        SELECT m.field_key, m.label, m.data_type, 'imputation', row_number() OVER (), m.expr
        FROM imputation m WHERE v_type = 'GP_PO_IMPUTATION'
        UNION ALL
        SELECT 'invoice_id_formula', 'Invoice Id (formula)', 'text', 'app', 999, '''1''::text' -- Salesforce formula "1" (ROSPBU and SJO)
        WHERE v_schema IN ('rospbu', 'sjo')
        UNION ALL
        SELECT 'of_number_text', 'N de OF (formula)', 'text', 'app', 998, 'i.of_number::text'   -- Salesforce formula TEXT(N de OF) (SJO only)
        WHERE v_schema = 'sjo'
        UNION ALL
        SELECT s.field_key, s.label, s.data_type, 'invoice', 100 + row_number() OVER (), s.expr
        FROM shared s WHERE s.field_key <> 'stage' OR v_schema = 'gpp'   -- the GP workflow stage only exists in GP
        UNION ALL
        SELECT ac.col,
               initcap(replace(CASE WHEN ac.typ = 'uuid' THEN regexp_replace(ac.col, '_id$', '') ELSE ac.col END, '_', ' ')),
               CASE WHEN ac.typ IN ('int2', 'int4', 'int8', 'numeric', 'float4', 'float8') THEN 'number'
                    WHEN ac.typ = 'date' THEN 'date'
                    WHEN ac.typ IN ('timestamptz', 'timestamp') THEN 'datetime'
                    WHEN ac.typ = 'bool' THEN 'boolean'
                    ELSE 'text' END,
               'app',
               1000 + ac.attnum,
               CASE WHEN ac.typ = 'uuid' THEN format('latam_v3.ufn_invoice_audit_label(%L, i.%I::text)', ac.col, ac.col)
                    ELSE format('i.%I', ac.col) END
        FROM app_columns ac
        WHERE NOT (v_type = 'INVOICE_HISTORY' AND ac.col IN (SELECT hh.field_key FROM history hh))
          AND NOT (v_type = 'GP_PO_LINES' AND ac.col = 'po_number')   -- the PO line's po_number wins; the invoice's is not offered there
    ) x
    ORDER BY x.sort_order;
END;
$$;
