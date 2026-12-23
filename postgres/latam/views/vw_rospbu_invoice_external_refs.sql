-- =====================================================================
-- latam.vw_rospbu_invoice_external_refs - the former app table rospbu_invoice_external_refs (replaced by the sheet tables on 2026-12-23), kept in the companion table
-- rospbu_invoice_app (columns ext_*; one external reference per invoice; user decision 2026-12-22: no child table). id = invoice_id = the app invoice id.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_rospbu_invoice_external_refs AS
SELECT
    a.id AS id,
    a.id AS invoice_id,
    a.ext_source_system::varchar(100) AS source_system,
    a.ext_external_key::varchar(200) AS external_key,
    a.ext_integration_id::uuid AS integration_id,
    a.ext_profile_id::uuid AS profile_id,
    a.ext_external_doc::jsonb AS external_doc,
    a.ext_source_changed_at::timestamptz(3) AS source_changed_at,
    a.ext_payload_hash::char(64) AS payload_hash,
    a.ext_source_state::varchar(20) AS source_state,
    a.ext_first_job_id::uuid AS first_job_id,
    a.ext_last_job_id::uuid AS last_job_id,
    a.ext_first_synced_at::timestamptz(0) AS first_synced_at,
    a.ext_last_synced_at::timestamptz(0) AS last_synced_at
FROM latam.rospbu_invoice_app a
WHERE a.ext_external_key IS NOT NULL;
ALTER VIEW latam.vw_rospbu_invoice_external_refs ALTER COLUMN source_state SET DEFAULT 'active'::character varying;
ALTER VIEW latam.vw_rospbu_invoice_external_refs ALTER COLUMN first_synced_at SET DEFAULT now();
ALTER VIEW latam.vw_rospbu_invoice_external_refs ALTER COLUMN last_synced_at SET DEFAULT now();
CREATE OR REPLACE FUNCTION latam.ufn_vw_rospbu_invoice_external_refs_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
    IF TG_OP = 'DELETE' THEN
        UPDATE latam.rospbu_invoice_app SET ext_source_system = NULL, ext_external_key = NULL, ext_integration_id = NULL, ext_profile_id = NULL, ext_external_doc = NULL, ext_source_changed_at = NULL, ext_payload_hash = NULL, ext_source_state = NULL, ext_first_job_id = NULL, ext_last_job_id = NULL, ext_first_synced_at = NULL, ext_last_synced_at = NULL WHERE id = OLD.invoice_id;
        RETURN OLD;
    END IF;
    UPDATE latam.rospbu_invoice_app SET ext_source_system = NEW.source_system, ext_external_key = NEW.external_key, ext_integration_id = NEW.integration_id, ext_profile_id = NEW.profile_id, ext_external_doc = NEW.external_doc, ext_source_changed_at = NEW.source_changed_at, ext_payload_hash = NEW.payload_hash, ext_source_state = NEW.source_state, ext_first_job_id = NEW.first_job_id, ext_last_job_id = NEW.last_job_id, ext_first_synced_at = NEW.first_synced_at, ext_last_synced_at = NEW.last_synced_at
    WHERE id = coalesce(NEW.invoice_id, OLD.invoice_id);
    IF NOT FOUND THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    NEW.id := coalesce(NEW.invoice_id, OLD.invoice_id);
    NEW.invoice_id := NEW.id;
    RETURN NEW;
END;
$$;
