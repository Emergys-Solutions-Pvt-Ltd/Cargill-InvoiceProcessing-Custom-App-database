-- =====================================================================
-- latam_v3.app_workflow_settings - per-application workflow settings and the config cache key
-- access_version: increased by trigger (ufn_workflow_config_audit) on every workflow config change,
-- so the API can cache the configuration per application and reload when the number moves.
-- Depends on: latam_v3.app_applications
-- Idempotent: creates the table when missing; the UPGRADES section brings
-- existing databases up to date. Run through deploy_schema.sql.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.app_workflow_settings (
    application_id              uuid            NOT NULL CONSTRAINT pk_workflow_settings PRIMARY KEY
                                CONSTRAINT fk_workflow_settings_application REFERENCES latam_v3.app_applications (id),
    access_version              bigint          NOT NULL DEFAULT 1,
    always_offer_current_status boolean         NOT NULL DEFAULT true,  -- "the current status is always offered"
    created_at                  timestamptz(0)  NOT NULL DEFAULT now(),
    updated_at                  timestamptz(0)  NOT NULL DEFAULT now()
);

-- ---- UPGRADES (append guarded changes; never edit the CREATE above for existing DBs) ----
