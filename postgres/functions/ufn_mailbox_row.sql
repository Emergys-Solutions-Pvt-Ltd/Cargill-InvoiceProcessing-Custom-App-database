-- =====================================================================
-- latam_v3.ufn_mailbox_row - builds latam_v3.udt_mailbox_detail_result for one registered mailbox
-- (module slug / name joined from latam_v3.app_modules). delta_link is never part of the result.
-- Shared by usp_mailbox_list / _get_by_id / _save so the shape is defined once.
-- Returns NULL when the mailbox does not exist.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.ufn_mailbox_row(p_mailbox_id uuid)
RETURNS latam_v3.udt_mailbox_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT ROW(
        mb.id, mb.address, mb.folder, mb.module_id, m.slug, m.name, mb.is_active,
        mb.last_polled_at, mb.last_error, mb.created_at, mb.updated_at
    )::latam_v3.udt_mailbox_detail_result
    FROM latam_v3.app_mailboxes mb
    JOIN latam_v3.app_modules m ON m.id = mb.module_id
    WHERE mb.id = p_mailbox_id;
$$;
