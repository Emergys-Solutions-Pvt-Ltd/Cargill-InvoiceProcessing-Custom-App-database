-- =====================================================================
-- latam_v3.app_settings - per-module settings (Admin Configuration "Save Changes")
-- Depends on: latam_v3.app_modules, latam_v3.app_auth_users
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_settings (
    module_id               uuid         NOT NULL CONSTRAINT pk_app_settings PRIMARY KEY
                                            CONSTRAINT fk_app_settings_module REFERENCES latam_v3.app_modules (id) ON DELETE CASCADE,
    enable_notifications    boolean         NOT NULL DEFAULT true,
    max_invoices_limit      integer         NOT NULL DEFAULT 100 CONSTRAINT ck_app_settings_max CHECK (max_invoices_limit >= 0),
    updated_by              uuid         NULL CONSTRAINT fk_app_settings_user REFERENCES latam_v3.app_auth_users (id),
    updated_at              timestamptz(0)  NOT NULL DEFAULT now()
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
