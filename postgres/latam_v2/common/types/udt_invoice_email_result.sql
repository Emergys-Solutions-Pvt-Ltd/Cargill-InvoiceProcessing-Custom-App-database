-- =====================================================================
-- "LATAM_V2".udt_invoice_email_result - RESPONSE type: the email an invoice came from.
-- LATAM_V2 has no source-email table: each BU rebuilds it from the email columns of its invoice row
-- (subject, description, client email, to / cc address, reception date). id = the invoice "Id".
-- attachments is always '[]' (no attachment table yet).
-- =====================================================================
-- Created only when missing: shared by GP / SJO / ROSPBU / common functions and types. A DROP ... CASCADE here would
-- silently drop every function returning it (and attributes of types using it) whenever this folder is redeployed alone.
-- To change it: drop it by hand, then redeploy everything (deploy_latam_v2.sql).
DO $$
BEGIN
    IF to_regtype('"LATAM_V2".udt_invoice_email_result') IS NULL THEN
        CREATE TYPE "LATAM_V2".udt_invoice_email_result AS (
            id             varchar(18),
            message_id     varchar(255),
            from_name      varchar(255),
            from_address   varchar(255),
            to_addresses   text,
            cc_addresses   text,
            subject        varchar(1000),
            body_text      text,
            received_at    timestamp(0) with time zone,
            attachments    jsonb
        );
    END IF;
END
$$;
