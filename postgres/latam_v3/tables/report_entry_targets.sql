CREATE TABLE IF NOT EXISTS latam_v3.report_entry_targets (
    id                   uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_entry_targets PRIMARY KEY,
    option_id            uuid          NOT NULL CONSTRAINT fk_report_entry_targets_option REFERENCES latam_v3.report_entry_options (id) ON DELETE CASCADE,
    priority             integer       NOT NULL DEFAULT 100,
    requires_group_codes text[]        NOT NULL DEFAULT '{}',
    report_id            uuid          NULL CONSTRAINT fk_report_entry_targets_report REFERENCES latam_v3.reports (id) ON DELETE SET NULL,
    report_name          varchar(200)  NULL,
    CONSTRAINT ck_report_entry_targets_report CHECK (report_id IS NOT NULL OR report_name IS NOT NULL)
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_entry_targets_priority ON latam_v3.report_entry_targets (option_id, priority);
