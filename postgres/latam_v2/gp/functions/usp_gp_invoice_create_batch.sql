-- =====================================================================
-- "LATAM_V2".usp_gp_invoice_create_batch - GP Create / Bulk upload: all-or-nothing insert into gp_invoice
-- (old gpp.usp_invoice_create_batch)
-- Request:  p_module_id (application_master.app_id of GP), p_created_by (acting user; the session's
--           app.user_id wins when set), p_invoices (jsonb array of "LATAM_V2".udt_gp_invoice_input)
-- Response: SETOF "LATAM_V2".udt_gp_code_result - the created invoice codes ("Name"), in request order
-- Rules (as before, adapted to LATAM_V2):
--   * required: row_no, invoice_code, vendor_name, cuit, amount, reception_date; status defaults to 'Pending'
--   * status must be a value of the GP picklist BMCRF_Status__c (matched case-insensitively)
--   * assigned user: active application_user that is Admin or has GP access
--   * invoice codes unique in the request and among visible gp_invoice rows ("Name")
--   * daily limit: application_config 'max_invoices_limit' of GP (default 100) on rows the app created today (UTC);
--     concurrent batches are serialised with a transaction advisory lock
--   * vendor: "BMCRF_CUIT__c" = the ROS CUIT (rospbu_cuit) whose "Name" is the CUIT, when one exists;
--     the CUIT / vendor name are always kept in "BMCRF_CUIT_Formula__c" / "BMCRF_Vendor_Name__c"
--     (no vendor rows are created: rospbu_cuit belongs to the ROS CUIT master data)
--   * country station: 'CCC - Station' or 'Station'; stored as the matching BMCRF_Country_Station__c picklist
--     value when there is one, else as given
--   * invoice_1a / invoice_2a have no gp_invoice column and are not stored
-- Errors:   CA400 bad input, CA404 module not found, CA409 invoice code exists / daily limit exceeded
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_invoice_create_batch(
    p_module_id   uuid,
    p_created_by  uuid,
    p_invoices    jsonb
)
RETURNS SETOF "LATAM_V2".udt_gp_code_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_msg           text;
    v_count         integer;
    v_limit         integer;
    v_created_today integer;
    v_app_code      text;
    v_actor         uuid := coalesce("LATAM_V2".ufn_current_user_id(), p_created_by);
    v_now           timestamptz := now();
BEGIN
    CREATE TEMP TABLE IF NOT EXISTS tmp_gp_invoice_input OF "LATAM_V2".udt_gp_invoice_input ON COMMIT DROP;
    TRUNCATE tmp_gp_invoice_input;
    INSERT INTO tmp_gp_invoice_input
    SELECT * FROM jsonb_populate_recordset(NULL::"LATAM_V2".udt_gp_invoice_input, coalesce(p_invoices, '[]'::jsonb));
    UPDATE tmp_gp_invoice_input SET status = coalesce(nullif(btrim(status), ''), 'Pending');

    SELECT count(*) INTO v_count FROM tmp_gp_invoice_input;
    IF v_count = 0 THEN
        RAISE EXCEPTION 'At least one invoice is required.' USING ERRCODE = 'CA400';
    END IF;

    SELECT a.app_code INTO v_app_code
    FROM "LATAM_V2".application_master a
    WHERE a.app_id = p_module_id AND a.is_active AND a.app_deleted_at IS NULL;
    IF v_app_code IS NULL THEN
        RAISE EXCEPTION 'Application module not found.' USING ERRCODE = 'CA404';
    END IF;
    IF upper(v_app_code) <> 'GP' THEN
        RAISE EXCEPTION 'The module does not belong to GP.' USING ERRCODE = 'CA400';
    END IF;

    SELECT string_agg('row ' || coalesce(row_no::text, '?'), ', ') INTO v_msg
    FROM tmp_gp_invoice_input
    WHERE row_no IS NULL OR nullif(btrim(invoice_code), '') IS NULL OR vendor_name IS NULL OR cuit IS NULL
       OR amount IS NULL OR reception_date IS NULL;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Missing required invoice fields (%).', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- Statuses come from the GP picklist BMCRF_Status__c; match codes case-insensitively
    UPDATE tmp_gp_invoice_input r SET status = s.value_code
    FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'BMCRF_Status__c') s
    WHERE lower(s.value_code) = lower(r.status);

    SELECT string_agg('row ' || row_no || ': ' || status, ', ') INTO v_msg
    FROM tmp_gp_invoice_input r
    WHERE NOT EXISTS (SELECT 1 FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'BMCRF_Status__c') s
                      WHERE s.value_code = r.status);
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invalid status (%). Allowed: %', v_msg,
            (SELECT string_agg(value_code, ', ' ORDER BY display_order NULLS LAST, value_label)
             FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'BMCRF_Status__c'))
            USING ERRCODE = 'CA400';
    END IF;

    -- "Assign To": same rule as Invoice Details (active, Admin or has access to GP)
    SELECT string_agg('row ' || row_no, ', ') INTO v_msg
    FROM tmp_gp_invoice_input r
    WHERE r.assigned_user_id IS NOT NULL AND NOT EXISTS (
        SELECT 1 FROM "LATAM_V2".application_user u
        WHERE u.user_id = r.assigned_user_id AND u.is_active AND u.app_deleted_at IS NULL
          AND (lower(u.user_type) = 'admin' OR u.has_gpp_access));
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'The assigned user must be active and have access to this application (%).', v_msg
            USING ERRCODE = 'CA400';
    END IF;

    UPDATE tmp_gp_invoice_input SET invoice_code = btrim(invoice_code);
    SELECT string_agg(invoice_code, ', ') INTO v_msg
    FROM (SELECT invoice_code FROM tmp_gp_invoice_input GROUP BY invoice_code HAVING count(*) > 1) d;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Duplicate invoice ids in request: %', v_msg USING ERRCODE = 'CA400';
    END IF;

    -- Daily limit; concurrent batches serialise on this lock (LATAM_V2 has no per-module settings row to lock)
    PERFORM pg_advisory_xact_lock(hashtext('LATAM_V2.usp_gp_invoice_create_batch'));

    SELECT string_agg(v.invoice_code, ', ') INTO v_msg
    FROM "LATAM_V2".vw_gp_invoice_summary v JOIN tmp_gp_invoice_input r ON r.invoice_code = v.invoice_code;
    IF v_msg IS NOT NULL THEN
        RAISE EXCEPTION 'Invoice id(s) already exist: %', v_msg USING ERRCODE = 'CA409';
    END IF;

    SELECT CASE WHEN c.config_value ~ '^\s*\d+\s*$' THEN btrim(c.config_value)::integer END INTO v_limit
    FROM "LATAM_V2".application_config c
    WHERE c.app_id = p_module_id AND c.config_key = 'max_invoices_limit' AND c.is_active AND c.app_deleted_at IS NULL
    ORDER BY c.app_created_at DESC NULLS LAST
    LIMIT 1;
    v_limit := coalesce(v_limit, 100);
    SELECT count(*) INTO v_created_today
    FROM "LATAM_V2".gp_invoice
    WHERE "Id" LIKE 'APP%' AND app_created_at >= date_trunc('day', now() AT TIME ZONE 'UTC') AT TIME ZONE 'UTC';
    IF v_created_today + v_count > v_limit THEN
        RAISE EXCEPTION 'Daily invoice limit of % would be exceeded (% already created today)', v_limit, v_created_today
            USING ERRCODE = 'CA409';
    END IF;

    BEGIN
        INSERT INTO "LATAM_V2".gp_invoice (
            "Id", "Name", "IsDeleted", "CreatedDate", "LastModifiedDate",
            "BMCRF_Invoice_Id__c", "BMCRF_CUIT__c", "BMCRF_CUIT_Formula__c", "BMCRF_Vendor_Name__c",
            "BMCRF_Country_Station__c", "BMCRF_Invoice_Total__c", "BMCRF_Invoice_currency__c", "BMCRF_Status__c",
            "BMCRF_Reception_Date_Time__c", "BMCRF_Email_Reception_Date__c", "BMCRF_Assigned_User__c",
            "BMCRF_IsManual__c", "BMCRF_Claim_Number__c", app_created_by, app_created_at)
        SELECT "LATAM_V2".ufn_new_record_id(), r.invoice_code, false, v_now, v_now,
               r.invoice_code, cu."Id", btrim(r.cuit), btrim(r.vendor_name),
               coalesce(st.value_code, nullif(btrim(r.country_station), '')), r.amount, 'ARS', r.status,
               to_char(r.reception_date, 'YYYY-MM-DD') || 'T00:00:00.000+0000',
               "LATAM_V2".ufn_gp_sf_datetime(r.email_reception_date), r.assigned_user_id::text,
               true, 0, v_actor::text, v_now
        FROM tmp_gp_invoice_input r
        LEFT JOIN LATERAL (
            SELECT c."Id" FROM "LATAM_V2".rospbu_cuit c
            WHERE c."Name" = btrim(r.cuit) AND c.app_deleted_at IS NULL AND NOT coalesce(c."IsDeleted", false)
            ORDER BY c."Id" LIMIT 1) cu ON true
        LEFT JOIN LATERAL (
            SELECT s.value_code FROM "LATAM_V2".ufn_picklist_values(p_module_id, 'BMCRF_Country_Station__c') s
            WHERE lower(s.value_code) = lower(btrim(r.country_station))
               OR lower(s.value_code) = lower((regexp_match(r.country_station, '^\s*[A-Za-z]{3}\s*-\s*(.*\S)\s*$'))[1])
            ORDER BY (lower(s.value_code) = lower(btrim(r.country_station))) DESC
            LIMIT 1) st ON true
        ORDER BY r.row_no;
    EXCEPTION
        WHEN string_data_right_truncation THEN
            RAISE EXCEPTION 'A value is too long for this field.' USING ERRCODE = 'CA400';
    END;

    RETURN QUERY
    SELECT r.invoice_code::varchar(255)
    FROM tmp_gp_invoice_input r
    ORDER BY r.row_no;
END;
$$;
