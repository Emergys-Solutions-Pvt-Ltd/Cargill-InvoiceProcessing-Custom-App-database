-- =====================================================================
-- "LATAM_V2".ufn_gp_ccpp_rows - gp_ccpp rows as "LATAM_V2".udt_gp_ccpp_result (shared by usp_gp_ccpp_list,
-- usp_gp_ccpp_save and usp_gp_invoice_get_by_code). Soft-deleted rows excluded.
-- Request:  p_invoice_id (gp_invoice."Id"; NULL = any invoice), p_id (gp_ccpp."Id"; NULL = all rows)
-- Response: SETOF "LATAM_V2".udt_gp_ccpp_result (unordered)
-- Column sources: see mapping/gp.md (old gpp.invoice_ccpps -> gp_ccpp).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_gp_ccpp_rows(p_invoice_id varchar, p_id varchar DEFAULT NULL)
RETURNS SETOF "LATAM_V2".udt_gp_ccpp_result
LANGUAGE sql
STABLE
AS $$
    SELECT (ROW(c."Id", c."BMCRF_Link_Invoice__c",
           NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL, NULL,          -- product .. tons_fc: no gp_ccpp column
           c."BMCRF_3er_jurisdiccion__c", c."BMCRF_AB__c", c."BMCRF_Aux__c", c."BMCRF_BP__c",
           c."BMCRF_Cantidad_Cerrada__c", c."BMCRF_Cantidad_Pendiente__c", c."BMCRF_Cantidad_Total__c",
           c."BMCRF_CC__c", c."BMCRF_CIA__c", c."BMCRF_GP_Codigo_Retencion__c", c."BMCRF_GP_Concepto_Retencion__c",
           c."BMCRF_Cotejo__c",
           "LATAM_V2".ufn_as_uuid(c.app_created_by), "LATAM_V2".ufn_user_name(c.app_created_by),
           c."BMCRF_Cuenta__c", c."BMCRF_CUIT__c", c."BMCRF_Descripcion_linea__c", c."BMCRF_Detalle_recepcion__c",
           c."BMCRF_Estado1__c", c."BMCRF_Estado2__c", c."BMCRF_Fecha_Recepcion__c",
           c."BMCRF_GCIA__c", c."Name", c."BMCRF_IIBBDES__c", c."BMCRF_IIBBORI__c",
           c."BMCRF_Importe_Cerrado__c"::text, c."BMCRF_Importe_Linea__c",
           c."BMCRF_Importe_Matcheado__c"::text, c."BMCRF_Importe_Pendiente__c", c."BMCRF_Importe_Total_Orden__c",
           c."BMCRF_IVA__c",
           NULL, NULL,                                                    -- updated_by / updated_by_name: no app_updated_by
           c."BMCRF_Linea__c", c."BMCRF_Moneda__c", c."BMCRF_MUN__c", c."BMCRF_Nro_Orden__c", c."BMCRF_Recepcion__c",
           c."BMCRF_Observation__c", c."BMCRF_Origen_destino_drei__c", c."OwnerId",
           c."BMCRF_PRACLO__c", c."BMCRF_PRAPTD__c", c."BMCRF_PRDGL__c", c."BMCRF_Prov__c",
           c."BMCRF_PRUORG__c", c."BMCRF_SUSS__c", c."BMCRF_GP_Tax_Area__c", c."BMCRF_Tipo_Orden__c",
           c."BMCRF_Tipo_Recep__c", c."BMCRF_Tomar_Linea__c", c."BMCRF_UniqueCCPP__c",
           c."BMCRF_Usuario__c", c."BMCRF_Zona_Fiscal__c"
           )::"LATAM_V2".udt_gp_ccpp_result).*
    FROM "LATAM_V2".gp_ccpp c
    WHERE (p_invoice_id IS NULL OR c."BMCRF_Link_Invoice__c" = p_invoice_id)
      AND (p_id IS NULL OR c."Id" = p_id)
      AND c.app_deleted_at IS NULL
      AND NOT coalesce(c."IsDeleted", false);
$$;
