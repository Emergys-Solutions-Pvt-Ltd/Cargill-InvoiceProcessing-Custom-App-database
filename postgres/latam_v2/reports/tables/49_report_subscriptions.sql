-- =====================================================================
-- latam_v3.report_subscriptions - reports a user subscribed to (Reports "Subscribed" filter)
-- Depends on: latam_v3.reports, latam_v3.app_auth_users
-- Declarative: the final shape of the table. Existing databases are brought to it by the
-- generated deployment plan (Build/generate-plan.sh, pgschema); never append ALTER statements here.
-- =====================================================================
CREATE TABLE IF NOT EXISTS latam_v3.report_subscriptions (
    report_id   uuid            NOT NULL CONSTRAINT fk_report_subscriptions_report REFERENCES latam_v3.reports (id) ON DELETE CASCADE,
    user_id     uuid            NOT NULL CONSTRAINT fk_report_subscriptions_user   REFERENCES latam_v3.app_auth_users (id) ON DELETE CASCADE,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_subscriptions PRIMARY KEY (report_id, user_id)
);

CREATE INDEX IF NOT EXISTS ix_report_subscriptions_user ON latam_v3.report_subscriptions (user_id);
