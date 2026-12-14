-- =====================================================================
-- latam_v3.usp_{{S}}_invoice_create_batch - {{APP}} "Create Invoice" (one row) and "Bulk Upload" (many rows)
-- Request:  p_module_id (a {{APP}} module), p_created_by (user id), p_invoices = JSON array whose
--           objects have the columns of latam_v3.udt_{{S}}_invoice_input (row_no, invoice_code, ...)
-- Response: SETOF latam_v3.udt_code_result - the invoice codes created, in request order
-- Behaviour: all-or-nothing (a function runs inside the caller's transaction). Vendors missing
--           by CUIT and stations missing by "CCC - Station Name" are created; a station value
--           that does not follow that pattern is stored as no station.
{{#sjo}}
--           SJO: vendor / CUIT / amount are optional (amount defaults to 0); country, BU and ERP
--           (code or name of an active Configuration item) and ID Fiscal are required.
{{/sjo}}
{{#rospbu}}
--           ROSPBU: vendor / CUIT / amount are optional (amount defaults to 0); Pais, BU and ERP,
--           when given, must be the code or name of an active Configuration item.
{{/rospbu}}
{{#gpp}}
--           Vendor name, CUIT and amount are required.
{{/gpp}}
--           assigned_user_id ("Assign To") must be an active user with access to the application.
-- Status:   (H-OR-DB-001) when the application has initial workflow states (latam_v3.app_workflow_states.is_initial),
--           a new invoice must start in one of them; no status = the first initial state (GP None, SJO / ROSPBU
--           Indexing). An application without initial states keeps the old rule: 'Pending' or any active status.
-- Errors:   CA400 empty request, missing fields, status not an initial workflow state / not an active latam_v3.app_statuses code,
--                 duplicate codes in the request{{^gpp}}, unknown country / BU / ERP{{/gpp}}, invalid assignee,
--                 module of another app
--           CA404 unknown module
--           CA409 invoice code already exists in {{APP}}, or the module's daily
--                 max_invoices_limit (latam_v3.app_settings) would be exceeded
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_{{S}}_invoice_create_batch(
    p_module_id     uuid,
    p_created_by    uuid,
    p_invoices      jsonb
)
RETURNS SETOF latam_v3.udt_code_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_msg           text;
    v_count         integer;
    v_limit         integer;
    v_created_today integer;
    v_app_id        uuid;
    v_schema        text;
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS tmp_{{S}}_invoice_input OF latam_v3.udt_{{S}}_invoice_input ON COMMIT DROP;
    TRUNCATE tmp_{{S}}_invoice_input;
    INSERT INTO tmp_{{S}}_invoice_input
    SELECT * FROM jsonb_populate_recordset(NULL::latam_v3.udt_{{S}}_invoice_input, coalesce(p_invoices, '[]'::jsonb));

    SELECT count(*) INTO v_count FROM tmp_{{S}}_invoice_input;
    IF v_count = 0 THEN
        RAISE EXCEPTION 'At least one invoice is required.' USING ERRCODE = 'CA400';
    END IF;

    SELECT m.application_id, a.db_schema INTO v_app_id, v_schema
    FROM latam_v3.app_modules m JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE m.id = p_module_id AND m.is_active;
    IF v_app_id IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF v_schema IS DISTINCT FROM '{{S}}' THEN
        RAISE EXCEPTION 'The module does not belong to {{APP}}.' USING ERRCODE = 'CA400';
    END IF;

{{#sjo}}
    UPDATE tmp_{{S}}_invoice_input SET amount = coalesce(amount, 0), id_fiscal = nullif(btrim(id_fiscal), '');
    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input
    WHERE row_no IS NULL OR invoice_code IS NULL OR reception_date IS NULL
       OR sjo_country IS NULL OR sjo_business_unit IS NULL OR sjo_erp IS NULL OR id_fiscal IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields: Country, BU, ERP and ID Fiscal (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
    -- vendor and CUIT go together: a CUIT without a vendor name cannot create the vendor
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input WHERE (vendor_name IS NULL) <> (cuit IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Vendor name and CUIT must be given together (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
{{/sjo}}
{{#rospbu}}
    UPDATE tmp_{{S}}_invoice_input
    SET amount = coalesce(amount, 0),
        retencion = coalesce(nullif(btrim(retencion), ''), 'No aplica'),
        currency_code = upper(coalesce(nullif(btrim(currency_code), ''), 'ARS')),
        rospbu_country = nullif(btrim(rospbu_country), ''),
        rospbu_business_unit = nullif(btrim(rospbu_business_unit), ''),
        rospbu_erp = nullif(btrim(rospbu_erp), '');
    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input
    WHERE row_no IS NULL OR invoice_code IS NULL OR reception_date IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
    -- vendor and CUIT go together: a CUIT without a vendor name cannot create the vendor
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input WHERE (vendor_name IS NULL) <> (cuit IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Vendor name and CUIT must be given together (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
{{/rospbu}}
{{#gpp}}
    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input
    WHERE row_no IS NULL OR invoice_code IS NULL OR vendor_name IS NULL OR cuit IS NULL
       OR amount IS NULL OR reception_date IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
{{/gpp}}

    -- Workflow: a new invoice starts in an initial state of the application (H-OR-DB-001)
    IF latam_v3.ufn_workflow_has_initial_status(v_app_id) THEN
        SELECT string_agg('row ' || row_no || ': ' || status, ', ') INTO v_msg
        FROM tmp_{{S}}_invoice_input r
        WHERE r.status IS NOT NULL AND latam_v3.ufn_workflow_initial_status(v_app_id, r.status) IS NULL;
        IF v_msg IS NOT NULL THEN
            RAISE EXCEPTION 'A new invoice must start in % (%).',
                (SELECT string_agg(s.status_code, ' or ' ORDER BY s.sort_order) FROM latam_v3.app_workflow_states s
                 WHERE s.application_id = v_app_id AND s.kind = 'STATUS' AND s.is_initial AND s.is_active), v_msg
                USING ERRCODE = 'CA400';
        END IF;
        UPDATE tmp_{{S}}_invoice_input SET status = latam_v3.ufn_workflow_initial_status(v_app_id, status);
    ELSE
        UPDATE tmp_{{S}}_invoice_input SET status = coalesce(status, 'Pending');
    END IF;

    -- Statuses come from Settings > Configuration (latam_v3.app_statuses); match codes case-insensitively
    UPDATE tmp_{{S}}_invoice_input r SET status = s.code
    FROM latam_v3.app_statuses s
    WHERE lower(s.code) = lower(r.status) AND s.is_active;

    SELECT string_agg('row ' || row_no || ': ' || status, ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input r
    WHERE NOT EXISTS (SELECT 1 FROM latam_v3.app_statuses s WHERE s.code = r.status AND s.is_active);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invalid status (%). Allowed: %', v_msg,
            (SELECT string_agg(code, ', ' ORDER BY sort_order) FROM latam_v3.app_statuses WHERE is_active)
            USING ERRCODE = 'CA400';
    END IF;

    -- "Assign To": same rule as Invoice Details (active, Admin or has access to the application)
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_{{S}}_invoice_input r
    WHERE r.assigned_user_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM latam_v3.app_auth_users u
        WHERE u.id = r.assigned_user_id AND u.status = 'Active'
          AND (u.role = 'Admin' OR EXISTS (SELECT 1 FROM latam_v3.app_auth_user_applications ua
                                           WHERE ua.user_id = u.id AND ua.application_id = v_app_id)));
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application (%).', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg(invoice_code, ', ') INTO v_msg
    FROM (SELECT invoice_code FROM tmp_{{S}}_invoice_input GROUP BY invoice_code HAVING count(*) > 1) d;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate invoice ids in request: %', v_msg USING ERRCODE = 'CA400';
    END IF;

{{#sjo}}
    -- SJO lists: country / BU / ERP by code or name (active items only)
    CREATE TEMP TABLE IF NOT EXISTS tmp_sjo_invoice_refs (
        row_no integer PRIMARY KEY, country_id uuid, business_unit_id uuid, erp_system_id uuid
    ) ON COMMIT DROP;
    TRUNCATE tmp_sjo_invoice_refs;
    INSERT INTO tmp_sjo_invoice_refs
    SELECT r.row_no,
           (SELECT c.id FROM latam_v3.app_countries c WHERE c.is_active
              AND (lower(c.code) = lower(btrim(r.sjo_country)) OR lower(c.name) = lower(btrim(r.sjo_country)))
            ORDER BY (lower(c.code) = lower(btrim(r.sjo_country))) DESC LIMIT 1),
           (SELECT b.id FROM latam_v3.app_business_units b WHERE b.is_active
              AND (lower(b.code) = lower(btrim(r.sjo_business_unit)) OR lower(b.name) = lower(btrim(r.sjo_business_unit)))
            ORDER BY (lower(b.code) = lower(btrim(r.sjo_business_unit))) DESC LIMIT 1),
           (SELECT e.id FROM latam_v3.sjo_erp_systems e WHERE e.is_active
              AND (lower(e.code) = lower(btrim(r.sjo_erp)) OR lower(e.name) = lower(btrim(r.sjo_erp)))
            ORDER BY (lower(e.code) = lower(btrim(r.sjo_erp))) DESC LIMIT 1)
    FROM tmp_{{S}}_invoice_input r;

    SELECT string_agg(
               'row ' || r.row_no || ': ' || concat_ws(', ',
                   CASE WHEN x.country_id IS NULL THEN 'country ' || r.sjo_country END,
                   CASE WHEN x.business_unit_id IS NULL THEN 'BU ' || r.sjo_business_unit END,
                   CASE WHEN x.erp_system_id IS NULL THEN 'ERP ' || r.sjo_erp END),
               '; ' ORDER BY r.row_no) INTO v_msg
    FROM tmp_{{S}}_invoice_input r JOIN tmp_sjo_invoice_refs x ON x.row_no = r.row_no
    WHERE x.country_id IS NULL OR x.business_unit_id IS NULL OR x.erp_system_id IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown or inactive values (%). Add them in Settings > Configuration.', v_msg
            USING ERRCODE = 'CA400';
    END IF;

{{/sjo}}
{{#rospbu}}
    -- ROSPBU lists (optional): Pais / BU / ERP by code or name (active items only)
    CREATE TEMP TABLE IF NOT EXISTS tmp_rospbu_invoice_refs (
        row_no integer PRIMARY KEY, country_id uuid, business_unit_id uuid, erp_system_id uuid
    ) ON COMMIT DROP;
    TRUNCATE tmp_rospbu_invoice_refs;
    INSERT INTO tmp_rospbu_invoice_refs
    SELECT r.row_no,
           (SELECT c.id FROM latam_v3.app_countries c WHERE c.is_active
              AND (lower(c.code) = lower(r.rospbu_country) OR lower(c.name) = lower(r.rospbu_country))
            ORDER BY (lower(c.code) = lower(r.rospbu_country)) DESC LIMIT 1),
           (SELECT b.id FROM latam_v3.app_business_units b WHERE b.is_active
              AND (lower(b.code) = lower(r.rospbu_business_unit) OR lower(b.name) = lower(r.rospbu_business_unit))
            ORDER BY (lower(b.code) = lower(r.rospbu_business_unit)) DESC LIMIT 1),
           (SELECT e.id FROM latam_v3.sjo_erp_systems e WHERE e.is_active
              AND (lower(e.code) = lower(r.rospbu_erp) OR lower(e.name) = lower(r.rospbu_erp))
            ORDER BY (lower(e.code) = lower(r.rospbu_erp)) DESC LIMIT 1)
    FROM tmp_{{S}}_invoice_input r;

    SELECT string_agg(
               'row ' || r.row_no || ': ' || concat_ws(', ',
                   CASE WHEN r.rospbu_country IS NOT NULL AND x.country_id IS NULL THEN 'country ' || r.rospbu_country END,
                   CASE WHEN r.rospbu_business_unit IS NOT NULL AND x.business_unit_id IS NULL THEN 'BU ' || r.rospbu_business_unit END,
                   CASE WHEN r.rospbu_erp IS NOT NULL AND x.erp_system_id IS NULL THEN 'ERP ' || r.rospbu_erp END),
               '; ' ORDER BY r.row_no) INTO v_msg
    FROM tmp_{{S}}_invoice_input r JOIN tmp_rospbu_invoice_refs x ON x.row_no = r.row_no
    WHERE (r.rospbu_country IS NOT NULL AND x.country_id IS NULL)
       OR (r.rospbu_business_unit IS NOT NULL AND x.business_unit_id IS NULL)
       OR (r.rospbu_erp IS NOT NULL AND x.erp_system_id IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown or inactive values (%). Add them in Settings > Configuration.', v_msg
            USING ERRCODE = 'CA400';
    END IF;

{{/rospbu}}
    SELECT string_agg(i.invoice_code, ', ') INTO v_msg
    FROM latam_v3.{{T}} i JOIN tmp_{{S}}_invoice_input r ON r.invoice_code = i.invoice_code;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invoice id(s) already exist: %', v_msg USING ERRCODE = 'CA409';
    END IF;

    -- Daily limit, with the module's settings row locked so concurrent batches serialise
    SELECT max_invoices_limit INTO v_limit FROM latam_v3.app_settings WHERE module_id = p_module_id FOR UPDATE;
    v_limit := coalesce(v_limit, 100);
    SELECT count(*) INTO v_created_today
    FROM latam_v3.{{T}}
    WHERE module_id = p_module_id AND created_at >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';
    IF v_created_today + v_count > v_limit THEN
        RAISE EXCEPTION 'Daily invoice limit of % would be exceeded (% already created today)', v_limit, v_created_today
            USING ERRCODE = 'CA409';
    END IF;

    -- Vendors by CUIT (first name in the request wins for new vendors)
    INSERT INTO latam_v3.app_vendors (legal_name, cuit)
    SELECT DISTINCT ON (cuit) vendor_name, cuit
    FROM tmp_{{S}}_invoice_input
    WHERE cuit IS NOT NULL
    ORDER BY cuit, row_no
    ON CONFLICT (cuit) DO NOTHING;

    -- Stations parsed from "CCC - Station Name"
    INSERT INTO latam_v3.app_country_stations (country_code, station_name)
    SELECT DISTINCT upper(p.parts[1]), p.parts[2]
    FROM tmp_{{S}}_invoice_input r
    CROSS JOIN LATERAL (SELECT regexp_match(r.country_station, '^\s*([A-Za-z]{3})\s*-\s*(.*\S)\s*$') AS parts) p
    WHERE p.parts IS NOT NULL
    ON CONFLICT (country_code, station_name) DO NOTHING;

    INSERT INTO latam_v3.{{T}}
        (invoice_code, module_id, vendor_id, station_id, invoice_1a, invoice_2a,
         amount, invoice_subtotal, status, reception_date, email_reception_date, assigned_user_id, created_by{{#sjo}},
         country_id, business_unit_id, erp_system_id, id_fiscal, ab_number, ab_name,
         flow_turn_down, critical_vendor, urgent_invoice{{/sjo}}{{#rospbu}},
         country_id, business_unit_id, erp_system_id, retencion, codigo_imputacion, nro_ar, cantidad, producto,
         np, nro_remito, filial, additional_info, numero_documento, general_comment, invoice_date, centro_emisor,
         due_date, currency_code, po_number, instrumento_pago, timbrado, bp_number, numero_liquidacion,
         branch_plant, tipo_operacion{{/rospbu}})
    SELECT r.invoice_code, p_module_id, v.id, cs.id, r.invoice_1a, r.invoice_2a,
           r.amount, r.amount, r.status, r.reception_date, r.email_reception_date, r.assigned_user_id, p_created_by{{#sjo}},
           x.country_id, x.business_unit_id, x.erp_system_id, r.id_fiscal,
           nullif(btrim(r.ab_number), ''), nullif(btrim(r.ab_name), ''),
           coalesce(r.flow_turn_down, false), coalesce(r.critical_vendor, false), coalesce(r.urgent_invoice, false){{/sjo}}{{#rospbu}},
           x.country_id, x.business_unit_id, x.erp_system_id, r.retencion, nullif(btrim(r.codigo_imputacion), ''),
           nullif(btrim(r.nro_ar), ''), r.cantidad, nullif(btrim(r.producto), ''), nullif(btrim(r.np), ''),
           nullif(btrim(r.nro_remito), ''), nullif(btrim(r.filial), ''), nullif(btrim(r.additional_info), ''),
           nullif(btrim(r.numero_documento), ''), nullif(btrim(r.general_comment), ''), r.invoice_date,
           nullif(btrim(r.centro_emisor), ''), r.due_date, r.currency_code, nullif(btrim(r.po_number), ''),
           nullif(btrim(r.instrumento_pago), ''), nullif(btrim(r.timbrado), ''), nullif(btrim(r.bp_number), ''),
           nullif(btrim(r.numero_liquidacion), ''), nullif(btrim(r.branch_plant), ''), nullif(btrim(r.tipo_operacion), ''){{/rospbu}}
    FROM tmp_{{S}}_invoice_input r
{{#sjo}}
    JOIN tmp_sjo_invoice_refs x ON x.row_no = r.row_no
{{/sjo}}
{{#rospbu}}
    JOIN tmp_rospbu_invoice_refs x ON x.row_no = r.row_no
{{/rospbu}}
    LEFT JOIN latam_v3.app_vendors v ON v.cuit = r.cuit
    CROSS JOIN LATERAL (SELECT regexp_match(r.country_station, '^\s*([A-Za-z]{3})\s*-\s*(.*\S)\s*$') AS parts) p
    LEFT JOIN latam_v3.app_country_stations cs ON cs.country_code = upper(p.parts[1]) AND cs.station_name = p.parts[2]
    ORDER BY r.row_no;

    RETURN QUERY
    SELECT r.invoice_code::varchar(60)
    FROM tmp_{{S}}_invoice_input r
    ORDER BY r.row_no;
END;
$$;
