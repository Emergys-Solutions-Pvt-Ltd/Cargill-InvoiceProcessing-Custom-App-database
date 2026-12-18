-- =====================================================================
-- latam_v3.report_views - when each user last opened a report (Reports "Recently Viewed" filter)
-- One row per report and user; usp_report_get updates viewed_at.
-- Depends on: latam_v3.reports, latam_v3.app_auth_users
-- Declarative: the final shape of the table. Existing databases are brought to it by the
-- generated deployment plan (Build/generate-plan.sh, pgschema); never append ALTER statements here.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.report_views (
    report_id  uuid            NOT NULL CONSTRAINT fk_report_views_report REFERENCES latam_v3.reports (id) ON DELETE CASCADE,
    user_id    uuid            NOT NULL CONSTRAINT fk_report_views_user   REFERENCES latam_v3.app_auth_users (id) ON DELETE CASCADE,
    viewed_at  timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_views PRIMARY KEY (report_id, user_id)
);

CREATE INDEX IF NOT EXISTS ix_report_views_user ON latam_v3.report_views (user_id, viewed_at DESC);
