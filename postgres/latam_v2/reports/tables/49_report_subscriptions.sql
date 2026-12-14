-- =====================================================================
-- "LATAM_V2".report_subscriptions - reports a user subscribed to (Reports "Subscribed" filter)
-- Depends on: "LATAM_V2".reports, app_auth.users
-- Declarative: the final shape of the table. Existing databases are brought to it by the
-- generated deployment plan (Build/generate-plan.sh, pgschema); never append ALTER statements here.
-- =====================================================================
CREATE TABLE IF NOT EXISTS "LATAM_V2".report_subscriptions (
    report_id   uuid            NOT NULL CONSTRAINT fk_report_subscriptions_report REFERENCES "LATAM_V2".reports (id) ON DELETE CASCADE,
    user_id     uuid            NOT NULL CONSTRAINT fk_report_subscriptions_user   REFERENCES app_auth.users (id) ON DELETE CASCADE,
    created_at  timestamptz(0)  NOT NULL DEFAULT now(),
    CONSTRAINT pk_report_subscriptions PRIMARY KEY (report_id, user_id)
);

CREATE INDEX IF NOT EXISTS ix_report_subscriptions_user ON "LATAM_V2".report_subscriptions (user_id);
