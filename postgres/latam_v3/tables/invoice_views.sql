-- =====================================================================
-- latam_v3.invoice_views - saved views of an application module's invoice list (app > Invoices, "View" filter)
-- A view is private to its creator unless is_public; only the creator changes or deletes it.
-- definition   what the list shows; the same keys as a report definition of type INVOICES (latam_v3.reports),
--              checked by latam_v3.ufn_report_build, without grouping:
--   { "columns": ["invoice_code", "status", ...],                 shown columns, in order; invoice_code is always first
--     "filters": [{ "field": "status", "operator": "equals", "value": "Pending" }],   all must match (AND)
--     "show":    "all" | "mine",                                 mine = invoices assigned to the user
--     "dateField" / "range" / "from" / "to",                     optional time frame
--     "sortBy":  "<field>" | null, "sortDir": "asc" | "desc" }
-- The built-in "All Invoices" view is not stored: latam_v3.ufn_invoice_view_default gives its definition.
-- The view a user last chose per app module is kept in latam_v3.app_auth_users.preferences (defaultViews).
-- Depends on: latam_v3.app_modules, latam_v3.app_auth_users
-- Declarative: the final shape of the table. Existing databases are brought to it by the
-- generated deployment plan (Build/generate-plan.sh, pgschema); never append ALTER statements here.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.invoice_views (
    id           uuid DEFAULT gen_random_uuid() CONSTRAINT pk_invoice_views PRIMARY KEY,
    module_id    uuid            NOT NULL CONSTRAINT fk_invoice_views_module REFERENCES latam_v3.app_modules (id) ON DELETE CASCADE,
    name         varchar(100)    NOT NULL,
    is_public    boolean         NOT NULL DEFAULT false,
    definition   jsonb           NOT NULL,
    created_by   uuid            NULL     CONSTRAINT fk_invoice_views_created_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    created_at   timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at   timestamptz(0)  NOT NULL DEFAULT now()
);

-- a user's view names are unique per module (two users may both have a "Pending" view)
CREATE UNIQUE INDEX IF NOT EXISTS uq_invoice_views_owner_name ON latam_v3.invoice_views (module_id, created_by, lower(name));
CREATE INDEX IF NOT EXISTS ix_invoice_views_module_public ON latam_v3.invoice_views (module_id, is_public);
