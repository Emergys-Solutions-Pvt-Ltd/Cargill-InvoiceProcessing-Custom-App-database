CREATE TABLE IF NOT EXISTS latam.report_entry_options (
    id                     uuid DEFAULT gen_random_uuid() CONSTRAINT pk_report_entry_options PRIMARY KEY,
    application_id         uuid          NOT NULL CONSTRAINT fk_report_entry_options_app REFERENCES latam.app_applications (id) ON DELETE CASCADE,
    entry_key              varchar(40)   NOT NULL,
    label                  varchar(200)  NOT NULL,
    sort_order             integer       NOT NULL DEFAULT 100,
    visible_to_group_codes text[]        NULL,
    folder_id              uuid          NULL CONSTRAINT fk_report_entry_options_folder REFERENCES latam.report_folders (id) ON DELETE CASCADE,
    is_active              boolean       NOT NULL DEFAULT true
);
CREATE UNIQUE INDEX IF NOT EXISTS uq_report_entry_options_key ON latam.report_entry_options (application_id, upper(entry_key));

