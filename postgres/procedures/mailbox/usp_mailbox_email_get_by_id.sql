-- =====================================================================
-- latam_v3.usp_mailbox_email_get_by_id - one received email for the application Inbox detail page
-- Request:  p_application_code (latam_v3.app_applications.code; exact match), p_email_id
-- Response: SETOF latam_v3.udt_mailbox_email_detail_result; no row when the email does not exist
--           or its mailbox's module belongs to another application.
--           attachment_count = non-inline attachments
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_mailbox_email_get_by_id(p_application_code text, p_email_id uuid)
RETURNS SETOF latam_v3.udt_mailbox_email_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT e.id, e.mailbox_id, mb.address, m.slug, m.name,
           e.from_name, e.from_address, e.to_addresses, e.cc_addresses,
           e.subject, e.body_text, e.received_at,
           (SELECT count(*)::integer
            FROM latam_v3.app_mailbox_email_attachments att
            WHERE att.mailbox_email_id = e.id AND NOT att.is_inline),
           e.status, e.status_note, e.invoice_id, e.created_at, e.updated_at
    FROM latam_v3.app_mailbox_emails e
    JOIN latam_v3.app_mailboxes mb   ON mb.id = e.mailbox_id
    JOIN latam_v3.app_modules m  ON m.id = mb.module_id
    JOIN latam_v3.app_applications a ON a.id = m.application_id
    WHERE e.id = p_email_id
      AND a.code = p_application_code;
$$;
