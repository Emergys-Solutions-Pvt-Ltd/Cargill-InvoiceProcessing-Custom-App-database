-- =====================================================================
-- latam.usp_mailbox_get_by_id - one registered mailbox (Settings > Email Registration)
-- Request:  p_mailbox_id
-- Response: SETOF latam.udt_mailbox_detail_result (no row when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.usp_mailbox_get_by_id(p_mailbox_id uuid)
RETURNS SETOF latam.udt_mailbox_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.*
    FROM latam.app_mailboxes mb
    CROSS JOIN LATERAL latam.ufn_mailbox_row(mb.id) r
    WHERE mb.id = p_mailbox_id;
$$;
