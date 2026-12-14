-- =====================================================================
-- latam_v3.usp_mailbox_get_by_id - one registered mailbox (Settings > Email Registration)
-- Request:  p_mailbox_id
-- Response: SETOF latam_v3.udt_mailbox_detail_result (no row when not found)
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_mailbox_get_by_id(p_mailbox_id uuid)
RETURNS SETOF latam_v3.udt_mailbox_detail_result
LANGUAGE sql
STABLE
AS $$
    SELECT r.*
    FROM latam_v3.app_mailboxes mb
    CROSS JOIN LATERAL latam_v3.ufn_mailbox_row(mb.id) r
    WHERE mb.id = p_mailbox_id;
$$;
