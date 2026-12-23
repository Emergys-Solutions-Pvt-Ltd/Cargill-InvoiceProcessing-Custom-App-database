-- =====================================================================
-- latam.vw_rospbu_invoice_source_emails - the former app table rospbu_invoice_source_emails (replaced by the sheet tables on 2026-12-23): the e-mail the invoice came from,
-- read from latam.app_mailbox_emails through rospbu_invoice_app.source_email_id (user decision 2026-12-22). Read-only.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_rospbu_invoice_source_emails AS
SELECT
    e.id,
    a.id AS invoice_id,
    e.internet_message_id::varchar(255) AS message_id,
    e.from_name,
    e.from_address,
    e.to_addresses,
    e.cc_addresses,
    e.subject,
    e.body_text,
    e.received_at,
    e.created_at
FROM latam.rospbu_invoice_app a
JOIN latam.app_mailbox_emails e ON e.id = a.source_email_id;
