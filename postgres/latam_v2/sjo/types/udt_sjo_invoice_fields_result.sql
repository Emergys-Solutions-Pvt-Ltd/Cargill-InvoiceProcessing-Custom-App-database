-- =====================================================================
-- "LATAM_V2".udt_sjo_invoice_fields_result - RESPONSE type: the SJO fields of one invoice
-- (sjo_fields column of usp_sjo_invoice_list / usp_sjo_invoice_get_by_code). Same columns, same order as the
-- old sjo.udt_invoice_sjo_fields_result. Changed: code / name / id_fiscal / ab_number are varchar(255)
-- (LATAM_V2 master and Salesforce column widths). The *_id columns are country_master.country_id,
-- business_unit_master.business_unit_id and erp_master.erp_id (NULL when the invoice's text value has no match).
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_sjo_invoice_fields_result CASCADE;
CREATE TYPE "LATAM_V2".udt_sjo_invoice_fields_result AS (
    country_id           uuid,
    country_code         varchar(255),
    country_name         varchar(255),
    business_unit_id     uuid,
    business_unit_code   varchar(255),
    business_unit_name   varchar(255),
    erp_system_id        uuid,
    erp_system_code      varchar(255),
    erp_system_name      varchar(255),
    id_fiscal            varchar(255),
    ab_number            varchar(255),
    ab_name              varchar(255),
    flow_turn_down       boolean,
    critical_vendor      boolean,
    urgent_invoice       boolean,
    updated_at           timestamp(0) with time zone
);
