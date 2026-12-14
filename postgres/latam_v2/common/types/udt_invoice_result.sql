-- =====================================================================
-- "LATAM_V2".udt_invoice_result - RESPONSE type: one invoice row of the list / detail (all BUs).
-- Same columns, in the same order, as the old app.udt_invoice_result, so the backend mapper is unchanged.
-- Changed: id is the Salesforce "Id" (varchar 18); status / text columns are wider (Salesforce picklists).
-- process_*, origin_*, destination_*, pdf_* have no LATAM_V2 source yet and come back NULL unless a BU fills them.
-- =====================================================================
-- Created only when missing: shared by GP / SJO / ROSPBU / common functions and types. A DROP ... CASCADE here would
-- silently drop every function returning it (and attributes of types using it) whenever this folder is redeployed alone.
-- To change it: drop it by hand, then redeploy everything (deploy_latam_v2.sql).
DO $$
BEGIN
    IF to_regtype('"LATAM_V2".udt_invoice_result') IS NULL THEN
        CREATE TYPE "LATAM_V2".udt_invoice_result AS (
            id                         varchar(18),
            invoice_code               varchar(255),
            module_slug                varchar(100),
            invoice_prefix             varchar(30),
            application_code           varchar(50),
            invoice_1a                 varchar(30),
            invoice_2a                 varchar(30),
            first_invoice_number       varchar(50),
            second_invoice_number      varchar(50),
            invoice_date               date,
            expiry_days                integer,
            invoice_expiry_date        timestamp(0) with time zone,
            support_team               boolean,
            pre_settlement_number      varchar(255),
            credit_note                boolean,
            currency_code              varchar(255),
            amount                     numeric(18,2),
            invoice_subtotal           numeric(18,2),
            invoice_subtotal_with_tax  numeric(18,2),
            status                     varchar(255),
            reception_date             date,
            email_reception_date       timestamp(0) with time zone,
            vendor_name                varchar(255),
            cuit                       varchar(255),
            country_station            varchar(255),
            pdf_attachment_id          uuid,
            pdf_file_name              varchar(255),
            pdf_title                  varchar(255),
            pdf_mime_type              varchar(100),
            process_id                 uuid,
            process_name               varchar(255),
            origin_city_id             uuid,
            origin_name                varchar(255),
            destination_city_id        uuid,
            destination_name           varchar(255),
            team_id                    uuid,
            team_name                  varchar(255),
            assigned_user_id           uuid,
            assigned_user_name         varchar(255),
            claim_number               numeric(18,2),
            additional_info            text,
            filenet_id                 varchar(255),
            created_by                 uuid,
            created_by_name            varchar(255),
            updated_by                 uuid,
            updated_by_name            varchar(255),
            is_manual                  boolean
        );
    END IF;
END
$$;
