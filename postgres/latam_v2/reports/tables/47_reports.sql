-- =====================================================================
-- "LATAM_V2".reports - saved reports of an application module (app > Reports tab, report builder)
-- A report is private to its creator unless is_public.
-- report_type  INVOICES (one row per invoice of the module) | INVOICE_HISTORY (one row per field change of
--              app.invoice_audit_log, with the invoice's fields)
-- definition   what the report shows (validated by "LATAM_V2".ufn_report_build; fields are "LATAM_V2".ufn_report_catalog keys):
--   { "columns":  ["invoice_code", "status", ...],                  shown columns, in order (1-100)
--     "filters":  [{ "field": "status", "operator": "equals", "value": "Pending,Approved" }],   all must match (AND)
--     "show":     "all" | "mine"                                   mine = assigned to (history: edited by) the user
--     "dateField": "<date field>" | null, "range": "all-time" | "last-90-days" | ... | "custom", "from" / "to": "YYYY-MM-DD"
--     "groupBy":  "<field>" | null,  "sortBy": "<field>" | null,  "sortDir": "asc" | "desc" }
-- status_code  legacy (first Reports version: results limited to one status); no longer written - the
--              status is a filter in definition now. Kept until dropping it is approved.
-- Depends on: app.app_modules, app.statuses, app_auth.users
-- Declarative: the final shape of the table. Existing databases are brought to it by the
-- generated deployment plan (Build/generate-plan.sh, pgschema); never append ALTER statements here.
-- =====================================================================
CREATE TABLE IF NOT EXISTS "LATAM_V2".reports (
    id           uuid DEFAULT gen_random_uuid() CONSTRAINT pk_reports PRIMARY KEY,
    module_id    uuid            NOT NULL CONSTRAINT fk_reports_module REFERENCES app.app_modules (id) ON DELETE CASCADE,
    name         varchar(200)    NOT NULL,
    description  varchar(1000)   NULL,
    is_public    boolean         NOT NULL DEFAULT false,
    report_type  varchar(20)     NOT NULL DEFAULT 'INVOICES'
                 CONSTRAINT ck_reports_type CHECK (report_type IN ('INVOICES', 'INVOICE_HISTORY')),
    definition   jsonb           NOT NULL DEFAULT '{}'::jsonb,
    status_code  varchar(20)     NULL     CONSTRAINT fk_reports_status REFERENCES app.statuses (code) ON UPDATE CASCADE,
    created_by   uuid            NULL     CONSTRAINT fk_reports_created_by REFERENCES app_auth.users (id) ON DELETE SET NULL,
    created_at   timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at   timestamptz(0)  NOT NULL DEFAULT now()
);

CREATE UNIQUE INDEX IF NOT EXISTS uq_reports_module_name ON "LATAM_V2".reports (module_id, lower(name));
CREATE INDEX IF NOT EXISTS ix_reports_module_created ON "LATAM_V2".reports (module_id, created_at DESC);

-- ---- UPGRADES (report builder v2, H-PO-PD-001) ----
-- Two more report kinds: GP_PO_LINES (GP PO number lines + their linked invoice) and GP_PO_IMPUTATION (PO Entry imputation lines).
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_constraint WHERE conname = 'ck_reports_type' AND conrelid = '"LATAM_V2".reports'::regclass
               AND pg_get_constraintdef(oid) NOT LIKE '%GP_PO_LINES%') THEN
        ALTER TABLE "LATAM_V2".reports DROP CONSTRAINT ck_reports_type;
        ALTER TABLE "LATAM_V2".reports ADD CONSTRAINT ck_reports_type
            CHECK (report_type IN ('INVOICES', 'INVOICE_HISTORY', 'GP_PO_LINES', 'GP_PO_IMPUTATION'));
    END IF;
END $$;
