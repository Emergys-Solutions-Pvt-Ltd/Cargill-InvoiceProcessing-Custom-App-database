-- =====================================================================
-- "LATAM_V2".ufn_rospbu_invoice_fields - the "ROSPBU Invoice Edit" fields of one invoice as jsonb
-- (rospbu_fields column of usp_rospbu_invoice_get_by_code; port of rospbu.ufn_invoice_rospbu_fields).
-- Request:  p_invoice_id  rospbu_invoice."Id"
-- Response: jsonb with the old keys. country / business_unit / erp_system = {id, code, name} of
--   country_master / business_unit_master / erp_master matched by code (then name) to the text in
--   "ROSPBU_Pais__c" / "ROSPBU_BU__c" / "ROSPBU_ERP__c"; id is NULL when the text matches no master row.
--   Where LATAM_V2 has duplicate columns, the labelled one of the ROSPBU Invoice Edit layout wins
--   (see mapping/rospbu.md). tipo_operacion (G_TIPO_OPER) has no column: always NULL.
-- =====================================================================
DROP FUNCTION IF EXISTS "LATAM_V2".ufn_rospbu_invoice_fields(varchar);
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_rospbu_invoice_fields(p_invoice_id varchar)
RETURNS jsonb
LANGUAGE sql
STABLE
AS $$
    SELECT jsonb_build_object(
               'country',            CASE WHEN f."ROSPBU_Pais__c" IS NOT NULL THEN jsonb_build_object(
                                         'id', c.country_id, 'code', coalesce(c.country_code, f."ROSPBU_Pais__c"),
                                         'name', coalesce(c.country_name, f."ROSPBU_Pais__c")) END,
               'business_unit',      CASE WHEN f."ROSPBU_BU__c" IS NOT NULL THEN jsonb_build_object(
                                         'id', bu.business_unit_id, 'code', coalesce(bu.business_unit_code, f."ROSPBU_BU__c"),
                                         'name', coalesce(bu.business_unit_name, f."ROSPBU_BU__c")) END,
               'erp_system',         CASE WHEN f."ROSPBU_ERP__c" IS NOT NULL THEN jsonb_build_object(
                                         'id', e.erp_id, 'code', coalesce(e.erp_code, f."ROSPBU_ERP__c"),
                                         'name', coalesce(e.erp_name, f."ROSPBU_ERP__c")) END,
               'retencion',          coalesce(f."ROSPBU_Withholding__c", 'No aplica'),
               'codigo_imputacion',  f."BMCRF_Inv_Codigo_imputaci_n__c",
               'nro_ar',             coalesce(f."BMCRF_Inv_Nro_AR__c", f."Nro_AR__c"),
               'cantidad',           coalesce(f."BMCRF_Inv_Cantidad__c", f."Cantidad__c"),
               'producto',           coalesce(f."BMCRF_Inv_Producto__c", f."Producto__c"),
               'np',                 f."BMCRF_Inv_NP__c",
               'nro_remito',         f."BMCRF_Inv_N_de_remito__c",
               'filial',             f."BMCRF_Inv_FILIAL__c",
               'additional_info',    f."BMCRF_Inv_Adicional_Info__c",
               'numero_documento',   coalesce(f."BMCRF_Inv_N_mero_de_Documento__c", f."ROSPBU_N_de_documento__c"),
               'general_comment',    f."ROSPBU_General_Comments__c",
               'total_fc',           coalesce(f."BMCRF_Inv_Total_de_la_FC__c", f."Total_de_la_FC__c", f."ROSPBU_Total_de_la_factura__c"),
               'invoice_date',       coalesce("LATAM_V2".ufn_rospbu_text_date(f."Fecha_de_Fc__c"),
                                              "LATAM_V2".ufn_rospbu_text_date(f."ROSPBU_Fecha_de_la_factura__c")),
               'centro_emisor',      f."Centro_Emisor__c",
               'due_date',           coalesce("LATAM_V2".ufn_rospbu_text_date(f."Fecha_de_Vencimiento__c"),
                                              "LATAM_V2".ufn_rospbu_text_date(f."ROSPB_Fecha_de_vencimiento_de_la_factura__c")),
               'currency_code',      coalesce(f."Moneda_de_la_Fc__c", f."ROSPBU_Moneda_de_la_factura__c"),
               'po_number',          coalesce(f."BMCRF_Inv_n_de_OC__c", f."ROSPBU_PO_Number__c"),
               'instrumento_pago',   coalesce(f."Instrumento_de_Pago__c", f."ROSPBU_Inst_De_Pago__c"),
               'timbrado',           f."Timbrado__c",
               'bp_number',          f."BMCRF_Inv_BP_Number__c",
               'numero_liquidacion', f."BMCRF_Inv_N_mero_de_Liquidaci_n__c",
               'branch_plant',       f."BMCRF_Inv_Branch_Plant__c",
               'tipo_operacion',     NULL::text
           )
    FROM "LATAM_V2".rospbu_invoice f
    LEFT JOIN LATERAL (SELECT x.* FROM "LATAM_V2".country_master x
                       WHERE x.app_deleted_at IS NULL
                         AND (lower(x.country_code) = lower(f."ROSPBU_Pais__c") OR lower(x.country_name) = lower(f."ROSPBU_Pais__c"))
                       ORDER BY (lower(x.country_code) = lower(f."ROSPBU_Pais__c")) DESC LIMIT 1) c ON true
    LEFT JOIN LATERAL (SELECT x.* FROM "LATAM_V2".business_unit_master x
                       WHERE x.app_deleted_at IS NULL
                         AND (lower(x.business_unit_code) = lower(f."ROSPBU_BU__c") OR lower(x.business_unit_name) = lower(f."ROSPBU_BU__c"))
                       ORDER BY (lower(x.business_unit_code) = lower(f."ROSPBU_BU__c")) DESC LIMIT 1) bu ON true
    LEFT JOIN LATERAL (SELECT x.* FROM "LATAM_V2".erp_master x
                       WHERE x.app_deleted_at IS NULL
                         AND (lower(x.erp_code) = lower(f."ROSPBU_ERP__c") OR lower(x.erp_name) = lower(f."ROSPBU_ERP__c"))
                       ORDER BY (lower(x.erp_code) = lower(f."ROSPBU_ERP__c")) DESC LIMIT 1) e ON true
    WHERE f."Id" = p_invoice_id;
$$;
