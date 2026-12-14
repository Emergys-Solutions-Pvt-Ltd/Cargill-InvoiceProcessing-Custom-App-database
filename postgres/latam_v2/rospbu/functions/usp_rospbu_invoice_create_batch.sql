-- =====================================================================
-- "LATAM_V2".usp_rospbu_invoice_create_batch - ROSPBU Create Invoice / Bulk Upload, all or nothing
-- (port of rospbu.usp_invoice_create_batch; backs the ROSPBU "create invoice" form RospbuInvoiceCreate)
-- Request:  p_module_id (application_master.app_id of ROSPBU), p_created_by (application_user.user_id; the actor
--           ufn_current_user_id() wins when set), p_invoices (jsonb array of udt_rospbu_invoice_input)
-- Response: SETOF udt_rospbu_code_result - the created invoice codes ("Name") in request order.
-- Rules (as before): defaults status 'Pending', amount 0, retención 'No aplica', currency 'ARS';
--   invoice code + reception date required; vendor name and CUIT together; status must be a
--   ROSPBU_Estado__c picklist value (case-insensitive); "Assign To" user active and Admin or ROSPBU access;
--   no duplicate codes in the request (CA400) or among visible invoices (CA409); País / BU / ERP by code or
--   name of country_master / business_unit_master / erp_master (active), stored as the master's code;
--   daily limit = application_config 'max_invoices_limit' of ROSPBU (default 100) on app-created rows (CA409).
--   Vendors: rospbu_cuit found by "Name" (= CUIT), created when missing ("Id" = ufn_new_record_id()).
-- Not stored (no LATAM_V2 column): invoice_1a, invoice_2a, country_station, email_reception_date, tipo_operacion.
-- Column mapping: postgres/latam_v2/mapping/rospbu.md.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_rospbu_invoice_create_batch(p_module_id uuid, p_created_by uuid, p_invoices jsonb)
RETURNS SETOF "LATAM_V2".udt_rospbu_code_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_msg           text;
    v_count         integer;
    v_limit         integer;
    v_created_today integer;
    v_app_code      text;
    v_actor         text := coalesce("LATAM_V2".ufn_current_user_id(), p_created_by)::text;
    v_now           timestamptz := now();
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS tmp_lv2_rospbu_invoice_input OF "LATAM_V2".udt_rospbu_invoice_input ON COMMIT DROP;
    TRUNCATE tmp_lv2_rospbu_invoice_input;
    INSERT INTO tmp_lv2_rospbu_invoice_input
    SELECT * FROM jsonb_populate_recordset(NULL::"LATAM_V2".udt_rospbu_invoice_input, coalesce(p_invoices, '[]'::jsonb));
    UPDATE tmp_lv2_rospbu_invoice_input SET status = coalesce(status, 'Pending');

    SELECT count(*) INTO v_count FROM tmp_lv2_rospbu_invoice_input;
    IF v_count = 0 THEN
        RAISE EXCEPTION 'At least one invoice is required.' USING ERRCODE = 'CA400';
    END IF;

    SELECT a.app_code INTO v_app_code
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id AND a.is_active AND a.app_deleted_at IS NULL;
    IF v_app_code IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF upper(v_app_code) <> 'ROSPBU' THEN
        RAISE EXCEPTION 'The module does not belong to ROSPBU.' USING ERRCODE = 'CA400';
    END IF;

    UPDATE tmp_lv2_rospbu_invoice_input
    SET amount = coalesce(amount, 0),
        retencion = coalesce(nullif(btrim(retencion), ''), 'No aplica'),
        currency_code = upper(coalesce(nullif(btrim(currency_code), ''), 'ARS')),
        rospbu_country = nullif(btrim(rospbu_country), ''),
        rospbu_business_unit = nullif(btrim(rospbu_business_unit), ''),
        rospbu_erp = nullif(btrim(rospbu_erp), '');
    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_lv2_rospbu_invoice_input
    WHERE row_no IS NULL OR invoice_code IS NULL OR reception_date IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields (%).', v_msg USING ERRCODE = 'CA400';
    END IF;
    -- vendor and CUIT go together: a CUIT without a vendor name cannot create the vendor
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_lv2_rospbu_invoice_input WHERE (vendor_name IS NULL) <> (cuit IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Vendor name and CUIT must be given together (%).', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- Statuses come from the ROSPBU_Estado__c picklist; match values case-insensitively
    UPDATE tmp_lv2_rospbu_invoice_input r SET status = s.value_code
    FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'ROSPBU_Estado__c') s
    WHERE lower(s.value_code) = lower(r.status);

    SELECT string_agg('row ' || row_no || ': ' || status, ', ') INTO v_msg
    FROM tmp_lv2_rospbu_invoice_input r
    WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'ROSPBU_Estado__c') s
                      WHERE s.value_code = r.status);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invalid status (%). Allowed: %', v_msg,
            (SELECT string_agg(value_code, ', ' ORDER BY display_order, value_code)
             FROM (SELECT value_code, min(display_order) AS display_order
                   FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'ROSPBU_Estado__c') GROUP BY value_code) s)
            USING ERRCODE = 'CA400';
    END IF;

    -- "Assign To": same rule as Invoice Details (active, Admin or has access to ROSPBU)
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_lv2_rospbu_invoice_input r
    WHERE r.assigned_user_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM "LATAM_V2".application_user u
        WHERE u.user_id = r.assigned_user_id AND u.is_active AND u.app_deleted_at IS NULL
          AND (lower(u.user_type) = 'admin' OR u.has_rospbu_access));
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application (%).', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg(invoice_code, ', ') INTO v_msg
    FROM (SELECT invoice_code FROM tmp_lv2_rospbu_invoice_input GROUP BY invoice_code HAVING count(*) > 1) d;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate invoice ids in request: %', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- ROSPBU lists (optional): País / BU / ERP by code or name (active items only), stored as the code
    CREATE TEMP TABLE IF NOT EXISTS tmp_lv2_rospbu_invoice_refs (
        row_no integer PRIMARY KEY, country_code varchar(255), business_unit_code varchar(255), erp_code varchar(255)
    ) ON COMMIT DROP;
    TRUNCATE tmp_lv2_rospbu_invoice_refs;
    INSERT INTO tmp_lv2_rospbu_invoice_refs
    SELECT r.row_no,
           (SELECT c.country_code FROM "LATAM_V2".country_master c WHERE c.is_active AND c.app_deleted_at IS NULL
              AND (lower(c.country_code) = lower(r.rospbu_country) OR lower(c.country_name) = lower(r.rospbu_country))
            ORDER BY (lower(c.country_code) = lower(r.rospbu_country)) DESC LIMIT 1),
           (SELECT b.business_unit_code FROM "LATAM_V2".business_unit_master b WHERE b.is_active AND b.app_deleted_at IS NULL
              AND (lower(b.business_unit_code) = lower(r.rospbu_business_unit) OR lower(b.business_unit_name) = lower(r.rospbu_business_unit))
            ORDER BY (lower(b.business_unit_code) = lower(r.rospbu_business_unit)) DESC LIMIT 1),
           (SELECT e.erp_code FROM "LATAM_V2".erp_master e WHERE e.is_active AND e.app_deleted_at IS NULL
              AND (lower(e.erp_code) = lower(r.rospbu_erp) OR lower(e.erp_name) = lower(r.rospbu_erp))
            ORDER BY (lower(e.erp_code) = lower(r.rospbu_erp)) DESC LIMIT 1)
    FROM tmp_lv2_rospbu_invoice_input r;

    SELECT string_agg(
               'row ' || r.row_no || ': ' || concat_ws(', ',
                   CASE WHEN r.rospbu_country IS NOT NULL AND x.country_code IS NULL THEN 'country ' || r.rospbu_country END,
                   CASE WHEN r.rospbu_business_unit IS NOT NULL AND x.business_unit_code IS NULL THEN 'BU ' || r.rospbu_business_unit END,
                   CASE WHEN r.rospbu_erp IS NOT NULL AND x.erp_code IS NULL THEN 'ERP ' || r.rospbu_erp END),
               '; ' ORDER BY r.row_no) INTO v_msg
    FROM tmp_lv2_rospbu_invoice_input r JOIN tmp_lv2_rospbu_invoice_refs x ON x.row_no = r.row_no
    WHERE (r.rospbu_country IS NOT NULL AND x.country_code IS NULL)
       OR (r.rospbu_business_unit IS NOT NULL AND x.business_unit_code IS NULL)
       OR (r.rospbu_erp IS NOT NULL AND x.erp_code IS NULL);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Unknown or inactive values (%). Add them in Settings > Configuration.', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    -- Concurrent batches serialise here (the old version locked the module's settings row)
    PERFORM pg_advisory_xact_lock(hashtext('LATAM_V2.usp_rospbu_invoice_create_batch'));

    SELECT string_agg(i."Name", ', ') INTO v_msg
    FROM "LATAM_V2".rospbu_invoice i JOIN tmp_lv2_rospbu_invoice_input r ON r.invoice_code = i."Name"
    WHERE i.app_deleted_at IS NULL AND NOT coalesce(i."IsDeleted", false);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invoice id(s) already exist: %', v_msg USING ERRCODE = 'CA409';
    END IF;

    -- Daily limit (application_config 'max_invoices_limit' of ROSPBU), counted on the rows the app created today (UTC)
    SELECT CASE WHEN btrim(cfg.config_value) ~ '^\d+$' THEN btrim(cfg.config_value)::integer END INTO v_limit
    FROM "LATAM_V2".application_config cfg
    WHERE cfg.app_id = p_module_id AND cfg.config_key = 'max_invoices_limit' AND cfg.is_active AND cfg.app_deleted_at IS NULL;
    v_limit := coalesce(v_limit, 100);
    SELECT count(*) INTO v_created_today
    FROM "LATAM_V2".rospbu_invoice
    WHERE "Id" LIKE 'APP%' AND "CreatedDate" >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';
    IF v_created_today + v_count > v_limit THEN
        RAISE EXCEPTION 'Daily invoice limit of % would be exceeded (% already created today)', v_limit, v_created_today
            USING ERRCODE = 'CA409';
    END IF;

    -- Vendors by CUIT ("Name" of rospbu_cuit; first name in the request wins for new vendors)
    INSERT INTO "LATAM_V2".rospbu_cuit ("Id", "IsDeleted", "Name", "ROSPBU_Vendor_Name__c", "ROSPBU_is_New_Cuit__c",
                                        "CreatedDate", "LastModifiedDate", app_created_by, app_created_at)
    SELECT "LATAM_V2".ufn_new_record_id(), false, n.cuit, n.vendor_name, true, v_now, v_now, v_actor, v_now
    FROM (SELECT DISTINCT ON (cuit) cuit, vendor_name
          FROM tmp_lv2_rospbu_invoice_input WHERE cuit IS NOT NULL ORDER BY cuit, row_no) n
    WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".rospbu_cuit c
                      WHERE c."Name" = n.cuit AND c.app_deleted_at IS NULL AND NOT coalesce(c."IsDeleted", false));

    INSERT INTO "LATAM_V2".rospbu_invoice
        ("Id", "IsDeleted", "Name", "CreatedDate", "LastModifiedDate", app_created_by, app_created_at,
         "ROSPBU_Source__c", "ROSPBU_ID_Fiscal__c", "ROSPBU_Estado__c", "ROSPBU_Fecha_de_recibido__c", "ROSPBU_Assign_To__c",
         "ROSPBU_Pais__c", "ROSPBU_BU__c", "ROSPBU_ERP__c", "ROSPBU_Withholding__c",
         "BMCRF_Inv_Total_de_la_FC__c", "BMCRF_Inv_Codigo_imputaci_n__c", "BMCRF_Inv_Nro_AR__c", "BMCRF_Inv_Cantidad__c",
         "BMCRF_Inv_Producto__c", "BMCRF_Inv_NP__c", "BMCRF_Inv_N_de_remito__c", "BMCRF_Inv_FILIAL__c",
         "BMCRF_Inv_Adicional_Info__c", "BMCRF_Inv_N_mero_de_Documento__c", "ROSPBU_General_Comments__c",
         "Fecha_de_Fc__c", "Centro_Emisor__c", "Fecha_de_Vencimiento__c", "Moneda_de_la_Fc__c", "BMCRF_Inv_n_de_OC__c",
         "Instrumento_de_Pago__c", "Timbrado__c", "BMCRF_Inv_BP_Number__c", "BMCRF_Inv_N_mero_de_Liquidaci_n__c",
         "BMCRF_Inv_Branch_Plant__c")
    SELECT "LATAM_V2".ufn_new_record_id(), false, r.invoice_code, v_now, v_now, v_actor, v_now,
           'Manual', v."Id", r.status, to_char(r.reception_date, 'YYYY-MM-DD'), r.assigned_user_id::text,
           x.country_code, x.business_unit_code, x.erp_code, r.retencion,
           r.amount, nullif(btrim(r.codigo_imputacion), ''), nullif(btrim(r.nro_ar), ''), r.cantidad::text,
           nullif(btrim(r.producto), ''), nullif(btrim(r.np), ''), nullif(btrim(r.nro_remito), ''), nullif(btrim(r.filial), ''),
           nullif(btrim(r.additional_info), ''), nullif(btrim(r.numero_documento), ''), nullif(btrim(r.general_comment), ''),
           to_char(r.invoice_date, 'YYYY-MM-DD'), nullif(btrim(r.centro_emisor), ''), to_char(r.due_date, 'YYYY-MM-DD'),
           r.currency_code, nullif(btrim(r.po_number), ''),
           nullif(btrim(r.instrumento_pago), ''), nullif(btrim(r.timbrado), ''), nullif(btrim(r.bp_number), ''),
           nullif(btrim(r.numero_liquidacion), ''), nullif(btrim(r.branch_plant), '')
    FROM tmp_lv2_rospbu_invoice_input r
    JOIN tmp_lv2_rospbu_invoice_refs x ON x.row_no = r.row_no
    LEFT JOIN LATERAL (SELECT c."Id" FROM "LATAM_V2".rospbu_cuit c
                       WHERE c."Name" = r.cuit AND c.app_deleted_at IS NULL AND NOT coalesce(c."IsDeleted", false)
                       ORDER BY c."CreatedDate" NULLS LAST, c."Id" LIMIT 1) v ON true
    ORDER BY r.row_no;

    RETURN QUERY
    SELECT r.invoice_code::varchar(60)
    FROM tmp_lv2_rospbu_invoice_input r
    ORDER BY r.row_no;
EXCEPTION
    WHEN string_data_right_truncation THEN
        RAISE EXCEPTION 'A ROSPBU field is too long (max 255 characters).' USING ERRCODE = 'CA400';
END;
$$;
