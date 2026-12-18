-- =====================================================================
-- latam_v3.gpp_po_imputations - GP PO Entry imputation lines (cost allocation of a PO entry), linked to a GP invoice
-- Source: Salesforce BMCRF_GP_PO_Entry_Imputation_Table__c, in our conventions (the amount is numeric so reports can sum it).
-- Read by the report kind GP_PO_IMPUTATION. How rows are filled in real use is a later task.
-- Depends on: latam_v3.gpp_invoices, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings existing databases up to date.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.gpp_po_imputations (
    id               uuid DEFAULT gen_random_uuid() CONSTRAINT pk_gpp_po_imputations PRIMARY KEY,
    invoice_id       uuid            NULL CONSTRAINT fk_gpp_po_imputations_invoice REFERENCES latam_v3.gpp_invoices (id) ON DELETE SET NULL,
    description      varchar(255)    NULL,   -- Descripcion
    asset_id         varchar(255)    NULL,   -- ID Activo
    amount           numeric(18,2)   NULL,   -- Importe
    imputation       varchar(255)    NULL,   -- Imputacion
    lm_aux           varchar(255)    NULL,   -- LM aux
    observations     varchar(255)    NULL,   -- Observaciones
    linked_invoices  text            NULL,   -- Linked Invoices (text list of invoice ids, as in Salesforce)
    created_by       uuid            NULL CONSTRAINT fk_gpp_po_imputations_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_by       uuid            NULL CONSTRAINT fk_gpp_po_imputations_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    created_at       timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at       timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS ix_gpp_po_imputations_invoice ON latam_v3.gpp_po_imputations (invoice_id);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
