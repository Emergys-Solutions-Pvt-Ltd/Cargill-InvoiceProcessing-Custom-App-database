-- =====================================================================
-- latam_v3.report_settings - report builder configuration (key / value), like Salesforce's company settings
--   fiscal_year_start_month   1-12, default 1 (January: fiscal = calendar until an Admin changes it)
--   default_week_start        0 = Sunday ... 6 = Saturday, default 1 (Monday): used when the user has no language
--   week_start.<language>     week start of users whose latam_v3.app_auth_users.preferences->>'language' is <language>
--                             (seeded: en = 0 Sunday as en_US, es = 1 Monday). Language codes are the ones of the preferences.
-- Read by ufn_report_setting / ufn_report_user_week_start; changed by usp_report_setting_save (Admin).
-- Depends on: latam_v3.app_auth_users
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.report_settings (
    key         varchar(60)   CONSTRAINT pk_report_settings PRIMARY KEY,
    value       varchar(100)  NOT NULL,
    description varchar(300)  NULL,
    updated_by  uuid          NULL CONSTRAINT fk_report_settings_updated_by REFERENCES latam_v3.app_auth_users (id) ON DELETE SET NULL,
    updated_at  timestamptz(0) NOT NULL DEFAULT now()
);

-- ---- UPGRADES ----
