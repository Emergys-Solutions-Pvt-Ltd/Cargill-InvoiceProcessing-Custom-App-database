-- =====================================================================
-- latam_v3.gpp_po_numbers - GP purchase order numbers linked to a GP invoice (one invoice has many PO lines)
-- Source: Salesforce BMCRF_GP_PONumber__c (PO Number, PO Count, PO Status, Linked Invoice), in our conventions.
-- Read by the report kind GP_PO_LINES (latam_v3.ufn_report_catalog). How rows are filled in real use (PO Entry,
-- ERP sync) is a later task; reports and tests only need the table.
-- Depends on: latam_v3.gpp_invoices, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.gpp_po_numbers (
    id           uuid DEFAULT gen_random_uuid() CONSTRAINT pk_gpp_po_numbers PRIMARY KEY,
    invoice_id   uuid            NULL CONSTRAINT fk_gpp_po_numbers_invoice REFERENCES latam_v3.gpp_invoices (id) ON DELETE SET NULL,
    po_number    varchar(255)    NOT NULL,
    po_count     numeric(16,2)   NULL,
    po_status    varchar(20)     NOT NULL DEFAULT 'Added'
                 CONSTRAINT ck_gpp_po_numbers_status CHECK (po_status IN ('Added', 'Approved')),
    created_by   uuid            NULL CONSTRAINT fk_gpp_po_numbers_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by   uuid            NULL CONSTRAINT fk_gpp_po_numbers_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    created_at   timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at   timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_gpp_po_numbers_invoice ON latam_v3.gpp_po_numbers (invoice_id);
CREATE INDEX IF NOT EXISTS ix_gpp_po_numbers_number  ON latam_v3.gpp_po_numbers (lower(po_number));

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
