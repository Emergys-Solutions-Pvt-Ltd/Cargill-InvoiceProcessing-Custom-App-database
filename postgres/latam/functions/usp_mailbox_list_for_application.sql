-- =====================================================================
-- latam.usp_mailbox_list_for_application - mailboxes for the application Inbox "Mailbox" filter
-- (non-admin users cannot use usp_mailbox_list / /api/mailboxes)
-- Request:  p_application_code (latam.app_applications.code; exact match)
-- Response: SETOF latam.udt_mailbox_option_result - every mailbox (active and inactive) whose module
--           belongs to the application, ordered lower(address), lower(folder), id
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_mailbox_list_for_application(p_application_code text)
RETURNS SETOF latam.udt_mailbox_option_result
LANGUAGE sql
STABLE
AS $$
    SELECT mb.id, mb.address, mb.folder, m.slug, m.name
    FROM latam.app_mailboxes mb
    JOIN latam.app_modules m  ON m.id = mb.module_id
    JOIN latam.app_applications a ON a.id = m.application_id
    WHERE a.code = p_application_code
    ORDER BY lower(mb.address), lower(mb.folder), mb.id;
$$;
