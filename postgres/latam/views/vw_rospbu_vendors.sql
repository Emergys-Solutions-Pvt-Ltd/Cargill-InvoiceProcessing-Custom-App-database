-- =====================================================================
-- latam.vw_rospbu_vendors - the ROSPBU vendors in the shape of the former app table app_vendors (replaced by the sheet tables on 2026-12-23) (id, legal_name, cuit, is_active,
-- created_at), over the Salesforce sheet latam.rospbu_cuit (Name = CUIT). id = a uuid made from the Salesforce Id (= vw_rospbu_invoices.vendor_id).
-- INSERT adds a CUIT row with a new 'APP...' Id, and is skipped when the CUIT exists (the old INSERT ... ON CONFLICT (cuit) DO NOTHING).
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_rospbu_vendors AS
SELECT
    latam.ufn_lf_text_uuid(c.id) AS id,
    coalesce(c.rospbu_vendor_name__c, c.name)::varchar(255) AS legal_name,
    c.name::varchar(20) AS cuit,
    NOT coalesce(latam.ufn_lf_try_bool(c.isdeleted), false) AS is_active,
    coalesce(latam.ufn_lf_try_ts(c.createddate), now())::timestamptz(0) AS created_at
FROM latam.rospbu_cuit c;

CREATE OR REPLACE FUNCTION latam.ufn_vw_rospbu_vendors_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_sf text;
BEGIN
    IF TG_OP <> 'INSERT' THEN
        RAISE EXCEPTION 'Vendors are maintained in the ROSPBU CUIT data.' USING ERRCODE = 'CA400';
    END IF;
    IF NEW.cuit IS NULL OR EXISTS (SELECT 1 FROM latam.rospbu_cuit c WHERE c.name = NEW.cuit) THEN
        RETURN NULL;
    END IF;
    v_sf := latam.ufn_lf_new_sf_id();
    INSERT INTO latam.rospbu_cuit (id, name, rospbu_vendor_name__c, isdeleted, createddate, lastmodifieddate)
    VALUES (v_sf, NEW.cuit, NEW.legal_name, ('false')::boolean, (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0),
            (to_char(now() AT TIME ZONE 'UTC', 'YYYY-MM-DD"T"HH24:MI:SS".000+0000"'))::timestamptz(0));
    NEW.id := latam.ufn_lf_text_uuid(v_sf);
    RETURN NEW;
END;
$$;
