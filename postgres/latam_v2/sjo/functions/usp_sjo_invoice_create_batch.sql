-- =====================================================================
-- "LATAM_V2".usp_sjo_invoice_create_batch - all-or-nothing insert of SJO invoices (Create Invoice / Bulk Upload;
-- port of sjo.usp_invoice_create_batch).
-- Rules kept: >= 1 row; module must be the SJO application; required invoice code, reception date, Country, BU,
--   ERP, ID Fiscal; vendor name and CUIT together; status = a value of the SJO_Estado__c picklist
--   (case-insensitive; NULL -> 'Indexing'); assigned user active and Admin or SJO access; no duplicate codes in
--   the request; Country / BU / ERP resolved by code or name (active country_master / business_unit_master /
--   erp_master rows); code must not exist ("Name", CA409); daily limit (CA409).
-- Changed: the vendor is the sjo_cuit row of the ID Fiscal (created when missing, see usp_sjo_cuit_ensure), the
--   CUIT input is not stored separately; country_station, invoice_2a and email_reception_date have no
--   sjo_invoice column and are ignored; the daily limit is application_config 'max_invoices_limit' of the SJO app
--   (default 100) and counts only app-created rows ("Id" LIKE 'APP%'); concurrent batches serialise on an
--   advisory lock instead of the app_settings row lock.
-- Stored: "Id" = ufn_new_record_id(), "Name" = invoice_code, "SJO_N_de_Factura__c" = invoice_1a,
--   "SJO_Total_de_la_factura__c" / "SJO_Subtotal__c" = amount, "SJO_Estado__c", "SJO_Fecha_de_recibido__c"
--   (YYYY-MM-DD), "SJO_Assign_To__c" = user uuid text, "SJO_Pais__c" / "SJO_BU__c" / "SJO_ERP__c" = master codes,
--   "SJO_ID_Fiscal__c" = sjo_cuit."Id", "SJO_A_B_Number__c", "SJO_A_B_Name__c", "SJO_Flow_Turn_check__c",
--   "SJO_Urgente__c" (critical vendor), "SJO_Urgent_Invoice__c", "SJO_Source__c" = 'Manual'.
-- Request:  p_module_id (SJO app_id), p_created_by (app user; the session actor wins), p_invoices (jsonb array
--           of "LATAM_V2".udt_sjo_invoice_input)
-- Response: SETOF "LATAM_V2".udt_sjo_code_result - the created codes in request order
-- Errors:   CA400 invalid input, CA404 module not found, CA409 code exists / daily limit
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_sjo_invoice_create_batch(p_module_id uuid, p_created_by uuid, p_invoices jsonb)
RETURNS SETOF "LATAM_V2".udt_sjo_code_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_msg           text;
    v_count         integer;
    v_limit         integer;
    v_created_today integer;
    v_app_code      text;
    v_actor         uuid := coalesce("LATAM_V2".ufn_current_user_id(), p_created_by);
    v_row           record;
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS tmp_lv2_sjo_invoice_input OF "LATAM_V2".udt_sjo_invoice_input ON COMMIT DROP;
    TRUNCATE tmp_lv2_sjo_invoice_input;
    INSERT INTO tmp_lv2_sjo_invoice_input
    SELECT * FROM jsonb_populate_recordset(NULL::"LATAM_V2".udt_sjo_invoice_input, coalesce(p_invoices, '[]'::jsonb));
    UPDATE tmp_lv2_sjo_invoice_input SET status = coalesce(nullif(btrim(status), ''), 'Indexing');

    SELECT count(*) INTO v_count FROM tmp_lv2_sjo_invoice_input;
    IF v_count = 0 THEN
        RAISE EXCEPTION 'At least one invoice is required.' USING ERRCODE = 'CA400';
    END IF;

    SELECT a.app_code INTO v_app_code
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id AND a.is_active AND a.app_deleted_at IS NULL;
    IF v_app_code IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF upper(v_app_code) <> 'SJO' THEN
        RAISE EXCEPTION 'The module does not belong to SJO.' USING ERRCODE = 'CA400';
    END IF;

    UPDATE tmp_lv2_sjo_invoice_input
       SET amount = coalesce(amount, 0), id_fiscal = nullif(btrim(id_fiscal), ''),
           invoice_code = nullif(btrim(invoice_code), ''),
           vendor_name = nullif(btrim(vendor_name), ''), cuit = nullif(btrim(cuit), '');
    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_lv2_sjo_invoice_input
    WHERE row_no IS NULL OR invoice_code IS NULL OR reception_date IS NULL
       OR sjo_country IS NULL OR sjo_business_unit IS NULL OR sjo_erp IS NULL OR id_fiscal IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields: Country, BU, ERP and ID Fiscal (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
    -- vendor and CUIT go together: a CUIT without a vendor name cannot create the vendor
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_lv2_sjo_invoice_input WHERE (vendor_name IS NULL) <> (cuit IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Vendor name and CUIT must be given together (%).', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- Statuses: active values of the SJO_Estado__c picklist; match case-insensitively
    UPDATE tmp_lv2_sjo_invoice_input r SET status = s.value_code
    FROM (SELECT DISTINCT value_code FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'SJO_Estado__c')) s
    WHERE lower(s.value_code) = lower(r.status);

    SELECT string_agg('row ' || row_no || ': ' || status, ', ') INTO v_msg
    FROM tmp_lv2_sjo_invoice_input r
    WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'SJO_Estado__c') s WHERE s.value_code = r.status);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invalid status (%). Allowed: %', v_msg,
            (SELECT string_agg(value_code, ', ' ORDER BY o) FROM (
                SELECT value_code, min(display_order) AS o
                FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'SJO_Estado__c') GROUP BY value_code) s)
            USING ERRCODE = 'CA400';
    END IF;

    -- "Assign To": same rule as Invoice Details (active, Admin or has SJO access)
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_lv2_sjo_invoice_input r
    WHERE r.assigned_user_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM "LATAM_V2".application_user u
        WHERE u.user_id = r.assigned_user_id AND u.is_active AND u.app_deleted_at IS NULL
          AND (lower(u.user_type) = 'admin' OR u.has_sjo_access));
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application (%).', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg(invoice_code, ', ') INTO v_msg
    FROM (SELECT invoice_code FROM tmp_lv2_sjo_invoice_input GROUP BY invoice_code HAVING count(*) > 1) d;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate invoice ids in request: %', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- SJO lists: country / BU / ERP by code or name (active master rows); stored as the master code
    CREATE TEMP TABLE IF NOT EXISTS tmp_lv2_sjo_invoice_refs (
        row_no integer PRIMARY KEY, country_code text, business_unit_code text, erp_code text, cuit_id varchar(18)
    ) ON COMMIT DROP;
    TRUNCATE tmp_lv2_sjo_invoice_refs;
    INSERT INTO tmp_lv2_sjo_invoice_refs (row_no, country_code, business_unit_code, erp_code)
    SELECT r.row_no,
           (SELECT c.country_code FROM "LATAM_V2".country_master c WHERE c.is_active AND c.app_deleted_at IS NULL
              AND (lower(c.country_code) = lower(btrim(r.sjo_country)) OR lower(c.country_name) = lower(btrim(r.sjo_country)))
            ORDER BY (lower(c.country_code) = lower(btrim(r.sjo_country))) DESC LIMIT 1),
           (SELECT b.business_unit_code FROM "LATAM_V2".business_unit_master b WHERE b.is_active AND b.app_deleted_at IS NULL
              AND (lower(b.business_unit_code) = lower(btrim(r.sjo_business_unit)) OR lower(b.business_unit_name) = lower(btrim(r.sjo_business_unit)))
            ORDER BY (lower(b.business_unit_code) = lower(btrim(r.sjo_business_unit))) DESC LIMIT 1),
           (SELECT e.erp_code FROM "LATAM_V2".erp_master e WHERE e.is_active AND e.app_deleted_at IS NULL
              AND (lower(e.erp_code) = lower(btrim(r.sjo_erp)) OR lower(e.erp_name) = lower(btrim(r.sjo_erp)))
            ORDER BY (lower(e.erp_code) = lower(btrim(r.sjo_erp))) DESC LIMIT 1)
    FROM tmp_lv2_sjo_invoice_input r;

    SELECT string_agg(
               'row ' || r.row_no || ': ' || concat_ws(', ',
                   CASE WHEN x.country_code IS NULL THEN 'country ' || r.sjo_country END,
                   CASE WHEN x.business_unit_code IS NULL THEN 'BU ' || r.sjo_business_unit END,
                   CASE WHEN x.erp_code IS NULL THEN 'ERP ' || r.sjo_erp END),
               '; ' ORDER BY r.row_no) INTO v_msg
    FROM tmp_lv2_sjo_invoice_input r JOIN tmp_lv2_sjo_invoice_refs x ON x.row_no = r.row_no
    WHERE x.country_code IS NULL OR x.business_unit_code IS NULL OR x.erp_code IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown or inactive values (%). Add them in Settings > Configuration.', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg(DISTINCT i."Name", ', ') INTO v_msg
    FROM "LATAM_V2".sjo_invoice i JOIN tmp_lv2_sjo_invoice_input r ON r.invoice_code = i."Name"
    WHERE i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invoice id(s) already exist: %', v_msg USING ERRCODE = 'CA409';
    END IF;

    -- Daily limit; concurrent batches serialise on a transaction advisory lock
    PERFORM pg_advisory_xact_lock(hashtext('LATAM_V2.usp_sjo_invoice_create_batch'));
    SELECT CASE WHEN btrim(c.config_value) ~ '^\d{1,9}$' THEN btrim(c.config_value)::integer END INTO v_limit
    FROM "LATAM_V2".application_config c
    WHERE c.app_id = p_module_id AND c.config_key = 'max_invoices_limit' AND c.is_active AND c.app_deleted_at IS NULL
    LIMIT 1;
    v_limit := coalesce(v_limit, 100);
    SELECT count(*) INTO v_created_today
    FROM "LATAM_V2".sjo_invoice
    WHERE "Id" LIKE 'APP%' AND app_created_at >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';
    IF v_created_today + v_count > v_limit THEN
        RAISE EXCEPTION 'Daily invoice limit of % would be exceeded (% already created today)', v_limit, v_created_today
            USING ERRCODE = 'CA409';
    END IF;

    -- Vendor = sjo_cuit row of the ID Fiscal (first row of the request wins for a new one)
    FOR v_row IN SELECT t.row_no, t.id_fiscal, t.vendor_name, t.ab_number, t.ab_name, x.country_code, x.business_unit_code
             FROM tmp_lv2_sjo_invoice_input t JOIN tmp_lv2_sjo_invoice_refs x ON x.row_no = t.row_no
             ORDER BY t.row_no
    LOOP
        UPDATE tmp_lv2_sjo_invoice_refs
           SET cuit_id = "LATAM_V2".usp_sjo_cuit_ensure(v_row.id_fiscal, v_row.vendor_name, v_row.ab_number, v_row.ab_name,
                                                         v_row.country_code, v_row.business_unit_code)
         WHERE row_no = v_row.row_no;
    END LOOP;

    INSERT INTO "LATAM_V2".sjo_invoice
        ("Id", "IsDeleted", "Name", "CreatedDate", "LastModifiedDate",
         "SJO_N_de_Factura__c", "SJO_Total_de_la_factura__c", "SJO_Subtotal__c", "SJO_Estado__c",
         "SJO_Fecha_de_recibido__c", "SJO_Assign_To__c",
         "SJO_Pais__c", "SJO_BU__c", "SJO_ERP__c", "SJO_ID_Fiscal__c", "SJO_A_B_Number__c", "SJO_A_B_Name__c",
         "SJO_Flow_Turn_check__c", "SJO_Urgente__c", "SJO_Urgent_Invoice__c", "SJO_Source__c",
         app_created_by, app_created_at)
    SELECT "LATAM_V2".ufn_new_record_id(), false, r.invoice_code, now(), now(),
           nullif(btrim(r.invoice_1a), ''), r.amount, r.amount, r.status,
           to_char(r.reception_date, 'YYYY-MM-DD'), r.assigned_user_id::text,
           x.country_code, x.business_unit_code, x.erp_code, x.cuit_id,
           nullif(btrim(r.ab_number), ''), nullif(btrim(r.ab_name), ''),
           coalesce(r.flow_turn_down, false), coalesce(r.critical_vendor, false), coalesce(r.urgent_invoice, false),
           'Manual',
           coalesce(v_actor::text, current_user), now()
    FROM tmp_lv2_sjo_invoice_input r
    JOIN tmp_lv2_sjo_invoice_refs x ON x.row_no = r.row_no
    ORDER BY r.row_no;

    RETURN QUERY
    SELECT r.invoice_code::varchar(255)
    FROM tmp_lv2_sjo_invoice_input r
    ORDER BY r.row_no;
END;
$$;
