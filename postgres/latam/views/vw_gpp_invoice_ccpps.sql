-- =====================================================================
-- latam.vw_gpp_invoice_ccpps - the former app table gpp_invoice_ccpps (replaced by the sheet tables on 2026-12-23) over the Salesforce sheet latam.gp_ccpp
-- (id = a uuid made from the Salesforce Id; invoice_id = the app invoice id of the linked GP invoice). Writes: INSTEAD OF trigger.
-- Generated once from the mapping (one-shot generator archived in shared/archive/latam-generator-retired/); edit this file directly.
-- =====================================================================
CREATE OR REPLACE VIEW latam.vw_gpp_invoice_ccpps AS
SELECT
    latam.ufn_lf_text_uuid(s.id) AS id,
    a.id AS invoice_id,
    NULL::varchar(100) AS product,
    NULL::varchar(200) AS legal_doc_issuer,
    NULL::varchar(50) AS status,
    NULL::numeric(18,2) AS value,
    NULL::numeric(10,2) AS km,
    NULL::numeric(18,2) AS tons,
    NULL::numeric(18,2) AS unit_rate,
    NULL::numeric(10,2) AS km_fc,
    NULL::numeric(18,2) AS tons_fc,
    s.bmcrf_3er_jurisdiccion__c::varchar(255) AS third_jurisdiction,
    s.bmcrf_ab__c::varchar(20) AS ab,
    s.bmcrf_aux__c::varchar(20) AS aux,
    s.bmcrf_bp__c::varchar(50) AS bp,
    latam.ufn_lf_try_numeric(s.bmcrf_cantidad_cerrada__c)::numeric(16,2) AS closed_quantity,
    latam.ufn_lf_try_numeric(s.bmcrf_cantidad_pendiente__c)::numeric(16,2) AS pending_quantity,
    latam.ufn_lf_try_numeric(s.bmcrf_cantidad_total__c)::numeric(16,2) AS total_quantity,
    s.bmcrf_cc__c::varchar(50) AS cc,
    s.bmcrf_cia__c::varchar(20) AS cia,
    s.bmcrf_gp_codigo_retencion__c::varchar(255) AS withholding_code,
    s.bmcrf_gp_concepto_retencion__c::varchar(255) AS withholding_concept,
    s.bmcrf_cotejo__c::varchar(20) AS matching,
    NULL::uuid AS created_by,
    s.bmcrf_cuenta__c::varchar(20) AS account,
    s.bmcrf_cuit__c::varchar(20) AS cuit,
    s.bmcrf_descripcion_linea__c::text AS line_description,
    s.bmcrf_detalle_recepcion__c::varchar(255) AS receipt_detail,
    s.bmcrf_estado1__c::varchar(50) AS status1,
    s.bmcrf_estado2__c::varchar(50) AS status2,
    s.bmcrf_fecha_recepcion__c::varchar(50) AS receipt_date,
    s.bmcrf_gcia__c::varchar(100) AS gcia,
    s.name::varchar(100) AS name,
    s.bmcrf_iibbdes__c::varchar(100) AS iibb_destination,
    s.bmcrf_iibbori__c::varchar(100) AS iibb_origin,
    s.bmcrf_importe_cerrado__c::varchar(20) AS closed_amount,
    latam.ufn_lf_try_numeric(s.bmcrf_importe_linea__c)::numeric(16,2) AS line_amount,
    s.bmcrf_importe_matcheado__c::varchar(20) AS matched_amount,
    latam.ufn_lf_try_numeric(s.bmcrf_importe_pendiente__c)::numeric(16,2) AS pending_amount,
    latam.ufn_lf_try_numeric(s.bmcrf_importe_total_orden__c)::numeric(16,2) AS order_total_amount,
    s.bmcrf_iva__c::varchar(100) AS vat,
    NULL::uuid AS updated_by,
    latam.ufn_lf_try_numeric(s.bmcrf_linea__c)::numeric(18,0) AS line,
    s.bmcrf_moneda__c::varchar(10) AS currency,
    s.bmcrf_mun__c::varchar(100) AS municipality,
    s.bmcrf_nro_orden__c::varchar(20) AS order_number,
    s.bmcrf_recepcion__c::varchar(20) AS receipt_number,
    s.bmcrf_observation__c::text AS observation,
    s.bmcrf_origen_destino_drei__c::varchar(255) AS origin_destination_drei,
    s.ownerid::text AS owner_legacy_id,
    s.bmcrf_praclo__c::varchar(20) AS praclo,
    s.bmcrf_praptd__c::varchar(20) AS praptd,
    s.bmcrf_prdgl__c::varchar(50) AS prdgl,
    s.bmcrf_prov__c::varchar(255) AS province,
    s.bmcrf_pruorg__c::varchar(20) AS pruorg,
    s.bmcrf_suss__c::varchar(100) AS suss,
    s.bmcrf_gp_tax_area__c::varchar(255) AS tax_area,
    s.bmcrf_tipo_orden__c::varchar(20) AS order_type,
    s.bmcrf_tipo_recep__c::varchar(20) AS receipt_type,
    s.bmcrf_tomar_linea__c::varchar(100) AS take_line,
    s.bmcrf_uniqueccpp__c::varchar(255) AS unique_ccpp,
    s.bmcrf_usuario__c::varchar(50) AS user_legacy_id,
    s.bmcrf_zona_fiscal__c::varchar(100) AS fiscal_zone,
    s.id::text AS sf_id
FROM latam.gp_ccpp s
LEFT JOIN latam.gp_invoice_app a ON a.sf_id = s.bmcrf_link_invoice__c;

CREATE OR REPLACE FUNCTION latam.ufn_vw_gpp_invoice_ccpps_write()
RETURNS trigger
LANGUAGE plpgsql
AS $$
DECLARE
    v_sf  text;
    v_err jsonb := '{}';
BEGIN
    IF TG_OP = 'DELETE' THEN
        DELETE FROM latam.gp_ccpp WHERE id = OLD.sf_id;
        RETURN OLD;
    END IF;
    IF TG_OP = 'INSERT' OR NEW.line_description IS DISTINCT FROM OLD.line_description THEN IF length(NEW.line_description::text) > 255 THEN v_err := v_err || jsonb_build_object('line_description', 'Too long (max 255 characters)'); END IF; END IF;
    IF TG_OP = 'INSERT' OR NEW.name IS DISTINCT FROM OLD.name THEN IF length(NEW.name::text) > 80 THEN v_err := v_err || jsonb_build_object('name', 'Too long (max 80 characters)'); END IF; END IF;
    IF TG_OP = 'INSERT' OR NEW.owner_legacy_id IS DISTINCT FROM OLD.owner_legacy_id THEN IF length(NEW.owner_legacy_id::text) > 18 THEN v_err := v_err || jsonb_build_object('owner_legacy_id', 'Too long (max 18 characters)'); END IF; END IF;
    PERFORM latam.ufn_lf_field_errors(v_err);
    IF TG_OP = 'INSERT' THEN
        v_sf := coalesce(NEW.sf_id, latam.ufn_lf_new_sf_id());
        INSERT INTO latam.gp_ccpp (id, bmcrf_link_invoice__c, bmcrf_3er_jurisdiccion__c, bmcrf_ab__c, bmcrf_aux__c, bmcrf_bp__c, bmcrf_cantidad_cerrada__c, bmcrf_cantidad_pendiente__c, bmcrf_cantidad_total__c, bmcrf_cc__c, bmcrf_cia__c, bmcrf_gp_codigo_retencion__c, bmcrf_gp_concepto_retencion__c, bmcrf_cotejo__c, bmcrf_cuenta__c, bmcrf_cuit__c, bmcrf_descripcion_linea__c, bmcrf_detalle_recepcion__c, bmcrf_estado1__c, bmcrf_estado2__c, bmcrf_fecha_recepcion__c, bmcrf_gcia__c, name, bmcrf_iibbdes__c, bmcrf_iibbori__c, bmcrf_importe_cerrado__c, bmcrf_importe_linea__c, bmcrf_importe_matcheado__c, bmcrf_importe_pendiente__c, bmcrf_importe_total_orden__c, bmcrf_iva__c, bmcrf_linea__c, bmcrf_moneda__c, bmcrf_mun__c, bmcrf_nro_orden__c, bmcrf_recepcion__c, bmcrf_observation__c, bmcrf_origen_destino_drei__c, ownerid, bmcrf_praclo__c, bmcrf_praptd__c, bmcrf_prdgl__c, bmcrf_prov__c, bmcrf_pruorg__c, bmcrf_suss__c, bmcrf_gp_tax_area__c, bmcrf_tipo_orden__c, bmcrf_tipo_recep__c, bmcrf_tomar_linea__c, bmcrf_uniqueccpp__c, bmcrf_usuario__c, bmcrf_zona_fiscal__c)
        VALUES (v_sf, latam.ufn_lf_invoice_sf_id('gpp', NEW.invoice_id), NEW.third_jurisdiction::text, NEW.ab::text, NEW.aux::text, NEW.bp::text, (NEW.closed_quantity::text)::numeric(18,2), (NEW.pending_quantity::text)::numeric(18,2), (NEW.total_quantity::text)::numeric(18,2), NEW.cc::text, NEW.cia::text, NEW.withholding_code::text, NEW.withholding_concept::text, NEW.matching::text, NEW.account::text, NEW.cuit::text, NEW.line_description::text, NEW.receipt_detail::text, NEW.status1::text, NEW.status2::text, NEW.receipt_date::text, NEW.gcia::text, NEW.name::text, NEW.iibb_destination::text, NEW.iibb_origin::text, NEW.closed_amount::text, (NEW.line_amount::text)::numeric(18,2), NEW.matched_amount::text, (NEW.pending_amount::text)::numeric(18,2), (NEW.order_total_amount::text)::numeric(18,2), NEW.vat::text, (NEW.line::text)::numeric(18,0), NEW.currency::text, NEW.municipality::text, NEW.order_number::text, NEW.receipt_number::text, NEW.observation::text, NEW.origin_destination_drei::text, NEW.owner_legacy_id::text, NEW.praclo::text, NEW.praptd::text, NEW.prdgl::text, NEW.province::text, NEW.pruorg::text, NEW.suss::text, NEW.tax_area::text, NEW.order_type::text, NEW.receipt_type::text, NEW.take_line::text, NEW.unique_ccpp::text, NEW.user_legacy_id::text, NEW.fiscal_zone::text);
    ELSE
        v_sf := OLD.sf_id;
        UPDATE latam.gp_ccpp s SET
            bmcrf_link_invoice__c = CASE WHEN NEW.invoice_id IS DISTINCT FROM OLD.invoice_id THEN latam.ufn_lf_invoice_sf_id('gpp', NEW.invoice_id) ELSE s.bmcrf_link_invoice__c END,
            bmcrf_3er_jurisdiccion__c = CASE WHEN NEW.third_jurisdiction IS DISTINCT FROM OLD.third_jurisdiction THEN NEW.third_jurisdiction::text ELSE s.bmcrf_3er_jurisdiccion__c END,
            bmcrf_ab__c = CASE WHEN NEW.ab IS DISTINCT FROM OLD.ab THEN NEW.ab::text ELSE s.bmcrf_ab__c END,
            bmcrf_aux__c = CASE WHEN NEW.aux IS DISTINCT FROM OLD.aux THEN NEW.aux::text ELSE s.bmcrf_aux__c END,
            bmcrf_bp__c = CASE WHEN NEW.bp IS DISTINCT FROM OLD.bp THEN NEW.bp::text ELSE s.bmcrf_bp__c END,
            bmcrf_cantidad_cerrada__c = CASE WHEN NEW.closed_quantity IS DISTINCT FROM OLD.closed_quantity THEN (NEW.closed_quantity::text)::numeric(18,2) ELSE s.bmcrf_cantidad_cerrada__c END,
            bmcrf_cantidad_pendiente__c = CASE WHEN NEW.pending_quantity IS DISTINCT FROM OLD.pending_quantity THEN (NEW.pending_quantity::text)::numeric(18,2) ELSE s.bmcrf_cantidad_pendiente__c END,
            bmcrf_cantidad_total__c = CASE WHEN NEW.total_quantity IS DISTINCT FROM OLD.total_quantity THEN (NEW.total_quantity::text)::numeric(18,2) ELSE s.bmcrf_cantidad_total__c END,
            bmcrf_cc__c = CASE WHEN NEW.cc IS DISTINCT FROM OLD.cc THEN NEW.cc::text ELSE s.bmcrf_cc__c END,
            bmcrf_cia__c = CASE WHEN NEW.cia IS DISTINCT FROM OLD.cia THEN NEW.cia::text ELSE s.bmcrf_cia__c END,
            bmcrf_gp_codigo_retencion__c = CASE WHEN NEW.withholding_code IS DISTINCT FROM OLD.withholding_code THEN NEW.withholding_code::text ELSE s.bmcrf_gp_codigo_retencion__c END,
            bmcrf_gp_concepto_retencion__c = CASE WHEN NEW.withholding_concept IS DISTINCT FROM OLD.withholding_concept THEN NEW.withholding_concept::text ELSE s.bmcrf_gp_concepto_retencion__c END,
            bmcrf_cotejo__c = CASE WHEN NEW.matching IS DISTINCT FROM OLD.matching THEN NEW.matching::text ELSE s.bmcrf_cotejo__c END,
            bmcrf_cuenta__c = CASE WHEN NEW.account IS DISTINCT FROM OLD.account THEN NEW.account::text ELSE s.bmcrf_cuenta__c END,
            bmcrf_cuit__c = CASE WHEN NEW.cuit IS DISTINCT FROM OLD.cuit THEN NEW.cuit::text ELSE s.bmcrf_cuit__c END,
            bmcrf_descripcion_linea__c = CASE WHEN NEW.line_description IS DISTINCT FROM OLD.line_description THEN NEW.line_description::text ELSE s.bmcrf_descripcion_linea__c END,
            bmcrf_detalle_recepcion__c = CASE WHEN NEW.receipt_detail IS DISTINCT FROM OLD.receipt_detail THEN NEW.receipt_detail::text ELSE s.bmcrf_detalle_recepcion__c END,
            bmcrf_estado1__c = CASE WHEN NEW.status1 IS DISTINCT FROM OLD.status1 THEN NEW.status1::text ELSE s.bmcrf_estado1__c END,
            bmcrf_estado2__c = CASE WHEN NEW.status2 IS DISTINCT FROM OLD.status2 THEN NEW.status2::text ELSE s.bmcrf_estado2__c END,
            bmcrf_fecha_recepcion__c = CASE WHEN NEW.receipt_date IS DISTINCT FROM OLD.receipt_date THEN NEW.receipt_date::text ELSE s.bmcrf_fecha_recepcion__c END,
            bmcrf_gcia__c = CASE WHEN NEW.gcia IS DISTINCT FROM OLD.gcia THEN NEW.gcia::text ELSE s.bmcrf_gcia__c END,
            name = CASE WHEN NEW.name IS DISTINCT FROM OLD.name THEN NEW.name::text ELSE s.name END,
            bmcrf_iibbdes__c = CASE WHEN NEW.iibb_destination IS DISTINCT FROM OLD.iibb_destination THEN NEW.iibb_destination::text ELSE s.bmcrf_iibbdes__c END,
            bmcrf_iibbori__c = CASE WHEN NEW.iibb_origin IS DISTINCT FROM OLD.iibb_origin THEN NEW.iibb_origin::text ELSE s.bmcrf_iibbori__c END,
            bmcrf_importe_cerrado__c = CASE WHEN NEW.closed_amount IS DISTINCT FROM OLD.closed_amount THEN NEW.closed_amount::text ELSE s.bmcrf_importe_cerrado__c END,
            bmcrf_importe_linea__c = CASE WHEN NEW.line_amount IS DISTINCT FROM OLD.line_amount THEN (NEW.line_amount::text)::numeric(18,2) ELSE s.bmcrf_importe_linea__c END,
            bmcrf_importe_matcheado__c = CASE WHEN NEW.matched_amount IS DISTINCT FROM OLD.matched_amount THEN NEW.matched_amount::text ELSE s.bmcrf_importe_matcheado__c END,
            bmcrf_importe_pendiente__c = CASE WHEN NEW.pending_amount IS DISTINCT FROM OLD.pending_amount THEN (NEW.pending_amount::text)::numeric(18,2) ELSE s.bmcrf_importe_pendiente__c END,
            bmcrf_importe_total_orden__c = CASE WHEN NEW.order_total_amount IS DISTINCT FROM OLD.order_total_amount THEN (NEW.order_total_amount::text)::numeric(18,2) ELSE s.bmcrf_importe_total_orden__c END,
            bmcrf_iva__c = CASE WHEN NEW.vat IS DISTINCT FROM OLD.vat THEN NEW.vat::text ELSE s.bmcrf_iva__c END,
            bmcrf_linea__c = CASE WHEN NEW.line IS DISTINCT FROM OLD.line THEN (NEW.line::text)::numeric(18,0) ELSE s.bmcrf_linea__c END,
            bmcrf_moneda__c = CASE WHEN NEW.currency IS DISTINCT FROM OLD.currency THEN NEW.currency::text ELSE s.bmcrf_moneda__c END,
            bmcrf_mun__c = CASE WHEN NEW.municipality IS DISTINCT FROM OLD.municipality THEN NEW.municipality::text ELSE s.bmcrf_mun__c END,
            bmcrf_nro_orden__c = CASE WHEN NEW.order_number IS DISTINCT FROM OLD.order_number THEN NEW.order_number::text ELSE s.bmcrf_nro_orden__c END,
            bmcrf_recepcion__c = CASE WHEN NEW.receipt_number IS DISTINCT FROM OLD.receipt_number THEN NEW.receipt_number::text ELSE s.bmcrf_recepcion__c END,
            bmcrf_observation__c = CASE WHEN NEW.observation IS DISTINCT FROM OLD.observation THEN NEW.observation::text ELSE s.bmcrf_observation__c END,
            bmcrf_origen_destino_drei__c = CASE WHEN NEW.origin_destination_drei IS DISTINCT FROM OLD.origin_destination_drei THEN NEW.origin_destination_drei::text ELSE s.bmcrf_origen_destino_drei__c END,
            ownerid = CASE WHEN NEW.owner_legacy_id IS DISTINCT FROM OLD.owner_legacy_id THEN NEW.owner_legacy_id::text ELSE s.ownerid END,
            bmcrf_praclo__c = CASE WHEN NEW.praclo IS DISTINCT FROM OLD.praclo THEN NEW.praclo::text ELSE s.bmcrf_praclo__c END,
            bmcrf_praptd__c = CASE WHEN NEW.praptd IS DISTINCT FROM OLD.praptd THEN NEW.praptd::text ELSE s.bmcrf_praptd__c END,
            bmcrf_prdgl__c = CASE WHEN NEW.prdgl IS DISTINCT FROM OLD.prdgl THEN NEW.prdgl::text ELSE s.bmcrf_prdgl__c END,
            bmcrf_prov__c = CASE WHEN NEW.province IS DISTINCT FROM OLD.province THEN NEW.province::text ELSE s.bmcrf_prov__c END,
            bmcrf_pruorg__c = CASE WHEN NEW.pruorg IS DISTINCT FROM OLD.pruorg THEN NEW.pruorg::text ELSE s.bmcrf_pruorg__c END,
            bmcrf_suss__c = CASE WHEN NEW.suss IS DISTINCT FROM OLD.suss THEN NEW.suss::text ELSE s.bmcrf_suss__c END,
            bmcrf_gp_tax_area__c = CASE WHEN NEW.tax_area IS DISTINCT FROM OLD.tax_area THEN NEW.tax_area::text ELSE s.bmcrf_gp_tax_area__c END,
            bmcrf_tipo_orden__c = CASE WHEN NEW.order_type IS DISTINCT FROM OLD.order_type THEN NEW.order_type::text ELSE s.bmcrf_tipo_orden__c END,
            bmcrf_tipo_recep__c = CASE WHEN NEW.receipt_type IS DISTINCT FROM OLD.receipt_type THEN NEW.receipt_type::text ELSE s.bmcrf_tipo_recep__c END,
            bmcrf_tomar_linea__c = CASE WHEN NEW.take_line IS DISTINCT FROM OLD.take_line THEN NEW.take_line::text ELSE s.bmcrf_tomar_linea__c END,
            bmcrf_uniqueccpp__c = CASE WHEN NEW.unique_ccpp IS DISTINCT FROM OLD.unique_ccpp THEN NEW.unique_ccpp::text ELSE s.bmcrf_uniqueccpp__c END,
            bmcrf_usuario__c = CASE WHEN NEW.user_legacy_id IS DISTINCT FROM OLD.user_legacy_id THEN NEW.user_legacy_id::text ELSE s.bmcrf_usuario__c END,
            bmcrf_zona_fiscal__c = CASE WHEN NEW.fiscal_zone IS DISTINCT FROM OLD.fiscal_zone THEN NEW.fiscal_zone::text ELSE s.bmcrf_zona_fiscal__c END
        WHERE s.id = v_sf;
    END IF;
    SELECT * INTO NEW FROM latam.vw_gpp_invoice_ccpps WHERE sf_id = v_sf;
    RETURN NEW;
END;
$$;
