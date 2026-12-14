-- =====================================================================
-- "LATAM_V2".usp_gp_ccpp_save - GP Invoice Detail "CCPP" tab: add (p_id NULL) or update one gp_ccpp row
-- (old gpp.usp_ccpp_save; same parameter names and order)
-- Request:  p_invoice_code ("Name" of the gp_invoice), p_user_id (acting application_user: app_created_by on insert),
--           p_id (gp_ccpp."Id", varchar 18 - was uuid), then the GP CCPP fields (see mapping/gp.md).
--           p_product, p_status, p_legal_doc_issuer, p_value, p_km, p_tons, p_unit_rate, p_km_fc, p_tons_fc have
--           no gp_ccpp column: accepted for API compatibility, not stored, no longer required.
--           p_closed_amount / p_matched_amount stay text but must be numbers (gp_ccpp stores numeric).
-- Response: "LATAM_V2".udt_gp_ccpp_result (the saved row)
-- Writes:   new rows get "Id" = ufn_new_record_id(), "BMCRF_Link_Invoice__c" = the invoice "Id",
--           "CreatedDate" / app_created_at = now(); every save sets "LastModifiedDate" = now()
-- Errors:   CA400 unknown acting user, closed / matched amount not a number, a value too long
--           CA404 invoice not found, or (on update) CCPP row not found / belongs to another invoice
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".usp_gp_ccpp_save(
    p_invoice_code              text,
    p_user_id                   uuid,
    p_product                   varchar,
    p_status                    varchar,
    p_id                        varchar  DEFAULT NULL,
    p_legal_doc_issuer          varchar  DEFAULT NULL,
    p_value                     numeric  DEFAULT NULL,
    p_km                        numeric  DEFAULT NULL,
    p_tons                      numeric  DEFAULT NULL,
    p_unit_rate                 numeric  DEFAULT NULL,
    p_km_fc                     numeric  DEFAULT NULL,
    p_tons_fc                   numeric  DEFAULT NULL,
    p_third_jurisdiction        varchar  DEFAULT NULL,
    p_ab                        varchar  DEFAULT NULL,
    p_aux                       varchar  DEFAULT NULL,
    p_bp                        varchar  DEFAULT NULL,
    p_closed_quantity           numeric  DEFAULT NULL,
    p_pending_quantity          numeric  DEFAULT NULL,
    p_total_quantity            numeric  DEFAULT NULL,
    p_cc                        varchar  DEFAULT NULL,
    p_cia                       varchar  DEFAULT NULL,
    p_withholding_code          varchar  DEFAULT NULL,
    p_withholding_concept       varchar  DEFAULT NULL,
    p_matching                  varchar  DEFAULT NULL,
    p_account                   varchar  DEFAULT NULL,
    p_cuit                      varchar  DEFAULT NULL,
    p_line_description          text     DEFAULT NULL,
    p_receipt_detail            varchar  DEFAULT NULL,
    p_status1                   varchar  DEFAULT NULL,
    p_status2                   varchar  DEFAULT NULL,
    p_receipt_date              varchar  DEFAULT NULL,
    p_gcia                      varchar  DEFAULT NULL,
    p_name                      varchar  DEFAULT NULL,
    p_iibb_destination          varchar  DEFAULT NULL,
    p_iibb_origin               varchar  DEFAULT NULL,
    p_closed_amount             varchar  DEFAULT NULL,
    p_line_amount               numeric  DEFAULT NULL,
    p_matched_amount            varchar  DEFAULT NULL,
    p_pending_amount            numeric  DEFAULT NULL,
    p_order_total_amount        numeric  DEFAULT NULL,
    p_vat                       varchar  DEFAULT NULL,
    p_line                      numeric  DEFAULT NULL,
    p_currency                  varchar  DEFAULT NULL,
    p_municipality              varchar  DEFAULT NULL,
    p_order_number              varchar  DEFAULT NULL,
    p_receipt_number            varchar  DEFAULT NULL,
    p_observation               text     DEFAULT NULL,
    p_origin_destination_drei   varchar  DEFAULT NULL,
    p_owner_legacy_id           text     DEFAULT NULL,
    p_praclo                    varchar  DEFAULT NULL,
    p_praptd                    varchar  DEFAULT NULL,
    p_prdgl                     varchar  DEFAULT NULL,
    p_province                  varchar  DEFAULT NULL,
    p_pruorg                    varchar  DEFAULT NULL,
    p_suss                      varchar  DEFAULT NULL,
    p_tax_area                  varchar  DEFAULT NULL,
    p_order_type                varchar  DEFAULT NULL,
    p_receipt_type              varchar  DEFAULT NULL,
    p_take_line                 varchar  DEFAULT NULL,
    p_unique_ccpp               varchar  DEFAULT NULL,
    p_user_legacy_id            varchar  DEFAULT NULL,
    p_fiscal_zone               varchar  DEFAULT NULL
)
RETURNS "LATAM_V2".udt_gp_ccpp_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_invoice_id      varchar(18);
    v_actor           uuid := coalesce(p_user_id, "LATAM_V2".ufn_current_user_id());
    v_closed_amount   numeric;
    v_matched_amount  numeric;
    v_id              varchar(18);
    v_result          "LATAM_V2".udt_gp_ccpp_result;
BEGIN
    SELECT v.id INTO v_invoice_id FROM "LATAM_V2".vw_gp_invoice_summary v WHERE v.invoice_code = p_invoice_code
    ORDER BY v.id LIMIT 1;
    IF v_invoice_id IS NULL THEN
        RAISE EXCEPTION 'Invoice not found.' USING ERRCODE = 'CA404';
    END IF;
    IF v_actor IS NULL OR NOT EXISTS (SELECT 1 FROM "LATAM_V2".application_user WHERE user_id = v_actor AND app_deleted_at IS NULL) THEN
        RAISE EXCEPTION 'Acting user not found.' USING ERRCODE = 'CA400';
    END IF;

    BEGIN
        v_closed_amount := nullif(btrim(p_closed_amount), '')::numeric;
    EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Closed amount must be a number.' USING ERRCODE = 'CA400';
    END;
    BEGIN
        v_matched_amount := nullif(btrim(p_matched_amount), '')::numeric;
    EXCEPTION WHEN invalid_text_representation THEN
        RAISE EXCEPTION 'Matched amount must be a number.' USING ERRCODE = 'CA400';
    END;

    BEGIN
        IF p_id IS NULL THEN
            INSERT INTO "LATAM_V2".gp_ccpp (
                "Id", "Name", "IsDeleted", "CreatedDate", "LastModifiedDate", "OwnerId", "BMCRF_Link_Invoice__c",
                "BMCRF_3er_jurisdiccion__c", "BMCRF_AB__c", "BMCRF_Aux__c", "BMCRF_BP__c",
                "BMCRF_Cantidad_Cerrada__c", "BMCRF_Cantidad_Pendiente__c", "BMCRF_Cantidad_Total__c",
                "BMCRF_CC__c", "BMCRF_CIA__c", "BMCRF_GP_Codigo_Retencion__c", "BMCRF_GP_Concepto_Retencion__c",
                "BMCRF_Cotejo__c", "BMCRF_Cuenta__c", "BMCRF_CUIT__c", "BMCRF_Descripcion_linea__c",
                "BMCRF_Detalle_recepcion__c", "BMCRF_Estado1__c", "BMCRF_Estado2__c", "BMCRF_Fecha_Recepcion__c",
                "BMCRF_GCIA__c", "BMCRF_IIBBDES__c", "BMCRF_IIBBORI__c", "BMCRF_Importe_Cerrado__c",
                "BMCRF_Importe_Linea__c", "BMCRF_Importe_Matcheado__c", "BMCRF_Importe_Pendiente__c",
                "BMCRF_Importe_Total_Orden__c", "BMCRF_IVA__c", "BMCRF_Linea__c", "BMCRF_Moneda__c", "BMCRF_MUN__c",
                "BMCRF_Nro_Orden__c", "BMCRF_Recepcion__c", "BMCRF_Observation__c", "BMCRF_Origen_destino_drei__c",
                "BMCRF_PRACLO__c", "BMCRF_PRAPTD__c", "BMCRF_PRDGL__c", "BMCRF_Prov__c", "BMCRF_PRUORG__c",
                "BMCRF_SUSS__c", "BMCRF_GP_Tax_Area__c", "BMCRF_Tipo_Orden__c", "BMCRF_Tipo_Recep__c",
                "BMCRF_Tomar_Linea__c", "BMCRF_UniqueCCPP__c", "BMCRF_Usuario__c", "BMCRF_Zona_Fiscal__c",
                app_created_by, app_created_at
            ) VALUES (
                "LATAM_V2".ufn_new_record_id(), p_name, false, now(), now(), p_owner_legacy_id, v_invoice_id,
                p_third_jurisdiction, p_ab, p_aux, p_bp,
                p_closed_quantity, p_pending_quantity, p_total_quantity,
                p_cc, p_cia, p_withholding_code, p_withholding_concept,
                p_matching, p_account, p_cuit, p_line_description,
                p_receipt_detail, p_status1, p_status2, p_receipt_date,
                p_gcia, p_iibb_destination, p_iibb_origin, v_closed_amount,
                p_line_amount, v_matched_amount, p_pending_amount,
                p_order_total_amount, p_vat, p_line, p_currency, p_municipality,
                p_order_number, p_receipt_number, p_observation, p_origin_destination_drei,
                p_praclo, p_praptd, p_prdgl, p_province, p_pruorg,
                p_suss, p_tax_area, p_order_type, p_receipt_type,
                p_take_line, p_unique_ccpp, p_user_legacy_id, p_fiscal_zone,
                v_actor::text, now()
            )
            RETURNING "Id" INTO v_id;
        ELSE
            UPDATE "LATAM_V2".gp_ccpp SET
                "Name" = p_name, "OwnerId" = p_owner_legacy_id, "LastModifiedDate" = now(),
                "BMCRF_3er_jurisdiccion__c" = p_third_jurisdiction, "BMCRF_AB__c" = p_ab, "BMCRF_Aux__c" = p_aux,
                "BMCRF_BP__c" = p_bp,
                "BMCRF_Cantidad_Cerrada__c" = p_closed_quantity, "BMCRF_Cantidad_Pendiente__c" = p_pending_quantity,
                "BMCRF_Cantidad_Total__c" = p_total_quantity,
                "BMCRF_CC__c" = p_cc, "BMCRF_CIA__c" = p_cia, "BMCRF_GP_Codigo_Retencion__c" = p_withholding_code,
                "BMCRF_GP_Concepto_Retencion__c" = p_withholding_concept, "BMCRF_Cotejo__c" = p_matching,
                "BMCRF_Cuenta__c" = p_account, "BMCRF_CUIT__c" = p_cuit, "BMCRF_Descripcion_linea__c" = p_line_description,
                "BMCRF_Detalle_recepcion__c" = p_receipt_detail, "BMCRF_Estado1__c" = p_status1,
                "BMCRF_Estado2__c" = p_status2, "BMCRF_Fecha_Recepcion__c" = p_receipt_date,
                "BMCRF_GCIA__c" = p_gcia, "BMCRF_IIBBDES__c" = p_iibb_destination, "BMCRF_IIBBORI__c" = p_iibb_origin,
                "BMCRF_Importe_Cerrado__c" = v_closed_amount, "BMCRF_Importe_Linea__c" = p_line_amount,
                "BMCRF_Importe_Matcheado__c" = v_matched_amount, "BMCRF_Importe_Pendiente__c" = p_pending_amount,
                "BMCRF_Importe_Total_Orden__c" = p_order_total_amount, "BMCRF_IVA__c" = p_vat,
                "BMCRF_Linea__c" = p_line, "BMCRF_Moneda__c" = p_currency, "BMCRF_MUN__c" = p_municipality,
                "BMCRF_Nro_Orden__c" = p_order_number, "BMCRF_Recepcion__c" = p_receipt_number,
                "BMCRF_Observation__c" = p_observation, "BMCRF_Origen_destino_drei__c" = p_origin_destination_drei,
                "BMCRF_PRACLO__c" = p_praclo, "BMCRF_PRAPTD__c" = p_praptd, "BMCRF_PRDGL__c" = p_prdgl,
                "BMCRF_Prov__c" = p_province, "BMCRF_PRUORG__c" = p_pruorg, "BMCRF_SUSS__c" = p_suss,
                "BMCRF_GP_Tax_Area__c" = p_tax_area, "BMCRF_Tipo_Orden__c" = p_order_type,
                "BMCRF_Tipo_Recep__c" = p_receipt_type, "BMCRF_Tomar_Linea__c" = p_take_line,
                "BMCRF_UniqueCCPP__c" = p_unique_ccpp, "BMCRF_Usuario__c" = p_user_legacy_id,
                "BMCRF_Zona_Fiscal__c" = p_fiscal_zone
            WHERE "Id" = p_id AND "BMCRF_Link_Invoice__c" = v_invoice_id
              AND app_deleted_at IS NULL AND NOT coalesce("IsDeleted", false)
            RETURNING "Id" INTO v_id;
            IF v_id IS NULL THEN
                RAISE EXCEPTION 'CCPP row not found for this invoice.' USING ERRCODE = 'CA404';
            END IF;
        END IF;
    EXCEPTION
        WHEN string_data_right_truncation THEN
            RAISE EXCEPTION 'A value is too long for this field.' USING ERRCODE = 'CA400';
    END;

    SELECT * INTO v_result FROM "LATAM_V2".ufn_gp_ccpp_rows(v_invoice_id, v_id);
    RETURN v_result;
END;
$$;
