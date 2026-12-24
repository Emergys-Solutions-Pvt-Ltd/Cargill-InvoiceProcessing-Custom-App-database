-- =====================================================================
-- Picklist reference data (latam.app_picklist_master / app_picklist_value_master).
-- Source: hosted LATAM_V2.picklist_master / picklist_value_master (Salesforce field metadata), exported 2026-12-24.
-- 83 picklists, 1373 values.
-- Insert-only and re-runnable: a picklist is matched by (application code, Salesforce object, field);
-- a value by (picklist, display_order). Rows an admin changed or added in the app are never overwritten.
-- Skipped for an application that does not exist yet (the deploy runs again after seed/seed.sql).
-- No ids are stored: ids come from gen_random_uuid() on each database.
-- Regenerate only from a corrected source; edit rows by hand for small changes.
-- =====================================================================
SET client_min_messages = warning;

INSERT INTO latam.app_picklist_master (application_id, sf_source_object_name, sf_source_field_api_name, sf_field_label, value_source_type, domain_code, source_basis)
SELECT a.id, v.obj, v.fld, v.lbl, v.typ, v.dom, v.basis
FROM (VALUES
    ('GP', 'GP-CCPP', 'BMCRF_GCIA__c', 'GCIA', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_IIBBDES__c', 'IIBBDES', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_IIBBORI__c', 'IIBBORI', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_IVA__c', 'IVA', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_MUN__c', 'MUN', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_SUSS__c', 'SUSS', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-CCPP', 'BMCRF_Zona_Fiscal__c', 'Zona Fiscal', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Country-Station-Branch-Plant', 'BMCRF_GP_Type__c', 'Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Aprobacion_ajuste__c', 'Aprobacion ajuste', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Branch_Plant__c', 'Branch Plant', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Center__c', 'Center', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Change_Process__c', 'Change Process', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Code_Type__c', 'Code Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Country_Station__c', 'Country Station', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Destination__c', 'Destination', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Doc_ajuste__c', 'Doc ajuste', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_DREI__c', 'D.R.E.I.', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_GP_Stage__c', 'Stage', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Inst_Payment__c', 'Inst Payment', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Invoice_currency__c', 'Invoice currency', 'LOOKUP_MASTER', 'CURRENCY', 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Invoice_Type__c', 'Invoice Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Order_Tyoe__c', 'Order Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Origin__c', 'Origin', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Pending_reason__c', 'Pending reason', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Producto__c', 'Producto', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Reject_reason__c', 'Reject reason', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Status__c', 'Status', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-Invoice', 'BMCRF_Subprocess__c', 'Sub Process', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('GP', 'GP-PO-Number', 'BMCRF_PO_Status__c', 'PO Status', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'Operator__c', 'Operator', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'ROSPBU_BU_Config__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'ROSPBU_Estado__c', 'ROSPBU Estado', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'ROSPBU_From_Address_Type__c', 'From Address Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'ROSPBU_Pais_Config__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'ROSPBU_Subproceso__c', 'Subproceso', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Configuration-Data', 'Type__c', 'Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-CUIT', 'ROSPBU_BU__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-CUIT', 'ROSPBU_Pais__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'Moneda_de_la_Fc__c', 'Moneda de la Fc', 'LOOKUP_MASTER', 'CURRENCY', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Anticipo__c', 'Anticipo', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Benef_Alternativo__c', 'Benef. Alternativo', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_BU__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Categoria_Excepcion__c', 'Categoria Excepcion', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Categoria_Rechazo__c', 'Categoria Rechazo', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_compania__c', 'compania', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Contiene_IVA__c', 'Contiene IVA', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_ERP__c', 'ERP', 'LOOKUP_MASTER', 'ERP', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Estado__c', 'Estado', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Expiry_Days__c', 'Expiry Days', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Invoice_Sub_Type__c', 'Invoice Sub Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Moneda_de_la_factura__c', 'Moneda de la factura', 'LOOKUP_MASTER', 'CURRENCY', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Pais__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Pais_de_destino__c', 'Pais de destino', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Source__c', 'Source', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Subproceso__c', 'Subproceso', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Team__c', 'Team', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Tipo_de_documento__c', 'Tipo de documento', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Tipo_de_registro__c', 'Tipo de registro', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('ROSPBU', 'ROSPBU-Invoice', 'ROSPBU_Withholding__c', 'Retencion', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'Operator__c', 'Operator', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'SJO_BU_Config__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'SJO_Estado__c', 'SJO Estado', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'SJO_From_Address_Type__c', 'From Address Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'SJO_Pais_Config__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'SJO_Subproceso__c', 'Subproceso', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Configuration-Data', 'Type__c', 'Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-CUIT', 'SJO_BU__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('SJO', 'SJO-CUIT', 'SJO_Pais__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_BU__c', 'BU', 'LOOKUP_MASTER', 'BUSINESS_UNIT', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Categoria_Excepcion__c', 'Categoria Excepcion', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Categoria_Rechazo__c', 'Categoria Rechazo', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_ERP__c', 'ERP', 'LOOKUP_MASTER', 'ERP', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Estado__c', 'Estado', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Expiry_Days__c', 'Expiry Days', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Instruction__c', 'Instruction', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Invoice_Sub_Type__c', 'Invoice Sub Type', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Moneda_de_la_factura__c', 'Moneda de la factura', 'LOOKUP_MASTER', 'CURRENCY', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Pais__c', 'Pais', 'LOOKUP_MASTER', 'COUNTRY', 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Source__c', 'Source', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Subproceso__c', 'Subproceso', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Team__c', 'Team', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Tipo_de_documento__c', 'Tipo de documento', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA'),
    ('SJO', 'SJO-Invoice', 'SJO_Tipo_de_registro__c', 'Tipo de registro', 'ADMIN_MANAGED_PICKLIST', NULL, 'SOURCE_METADATA')
) AS v (app, obj, fld, lbl, typ, dom, basis)
JOIN latam.app_applications a ON lower(a.code) = lower(v.app)
ON CONFLICT ON CONSTRAINT uq_picklist_master_source_field DO NOTHING;

-- GP | GP-CCPP | BMCRF_GCIA__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_GCIA__c',
     (VALUES
         ('GCIA 1', 'GCIA 1', 1, 'SOURCE_METADATA'),
         ('GCIA 2', 'GCIA 2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_IIBBDES__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_IIBBDES__c',
     (VALUES
         ('IIBBDES1', 'IIBBDES1', 1, 'SOURCE_METADATA'),
         ('IIBBDES2', 'IIBBDES2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_IIBBORI__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_IIBBORI__c',
     (VALUES
         ('IIBBORI1', 'IIBBORI1', 1, 'SOURCE_METADATA'),
         ('IIBBORI2', 'IIBBORI2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_IVA__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_IVA__c',
     (VALUES
         ('IVA 1', 'IVA 1', 1, 'SOURCE_METADATA'),
         ('IVA 2', 'IVA 2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_MUN__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_MUN__c',
     (VALUES
         ('MUN 1', 'MUN 1', 1, 'SOURCE_METADATA'),
         ('MUN 2', 'MUN 2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_SUSS__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_SUSS__c',
     (VALUES
         ('SUSS 1', 'SUSS 1', 1, 'SOURCE_METADATA'),
         ('SUSS 2', 'SUSS 2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-CCPP | BMCRF_Zona_Fiscal__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-CCPP' AND p.sf_source_field_api_name = 'BMCRF_Zona_Fiscal__c',
     (VALUES
         ('Zona Fiscal1', 'Zona Fiscal1', 1, 'SOURCE_METADATA'),
         ('Zona Fiscal2', 'Zona Fiscal2', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Country-Station-Branch-Plant | BMCRF_GP_Type__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Country-Station-Branch-Plant' AND p.sf_source_field_api_name = 'BMCRF_GP_Type__c',
     (VALUES
         ('Branch Plant', 'Branch Plant', 1, 'SOURCE_METADATA'),
         ('Country Station', 'Country Station', 2, 'SOURCE_METADATA'),
         ('Center', 'Center', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Aprobacion_ajuste__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Aprobacion_ajuste__c',
     (VALUES
         ('BU', 'BU', 1, 'SOURCE_METADATA'),
         ('CBS', 'CBS', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Branch_Plant__c  (586 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Branch_Plant__c',
     (VALUES
         ('100T0102', '100T0102', 1, 'SOURCE_METADATA'),
         ('100T0105', '100T0105', 2, 'SOURCE_METADATA'),
         ('100T0106', '100T0106', 3, 'SOURCE_METADATA'),
         ('100T0107', '100T0107', 4, 'SOURCE_METADATA'),
         ('100T0108', '100T0108', 5, 'SOURCE_METADATA'),
         ('100T0109', '100T0109', 6, 'SOURCE_METADATA'),
         ('100T0112', '100T0112', 7, 'SOURCE_METADATA'),
         ('100T0113', '100T0113', 8, 'SOURCE_METADATA'),
         ('100T0115', '100T0115', 9, 'SOURCE_METADATA'),
         ('100T0117', '100T0117', 10, 'SOURCE_METADATA'),
         ('100T0118', '100T0118', 11, 'SOURCE_METADATA'),
         ('100T0119', '100T0119', 12, 'SOURCE_METADATA'),
         ('100T0121', '100T0121', 13, 'SOURCE_METADATA'),
         ('100T0126', '100T0126', 14, 'SOURCE_METADATA'),
         ('100T0127', '100T0127', 15, 'SOURCE_METADATA'),
         ('100T0128', '100T0128', 16, 'SOURCE_METADATA'),
         ('100T0129', '100T0129', 17, 'SOURCE_METADATA'),
         ('100T0130', '100T0130', 18, 'SOURCE_METADATA'),
         ('100T0131', '100T0131', 19, 'SOURCE_METADATA'),
         ('100T0132', '100T0132', 20, 'SOURCE_METADATA'),
         ('100T0137', '100T0137', 21, 'SOURCE_METADATA'),
         ('100T0138', '100T0138', 22, 'SOURCE_METADATA'),
         ('100T0173', '100T0173', 23, 'SOURCE_METADATA'),
         ('100T0174', '100T0174', 24, 'SOURCE_METADATA'),
         ('100T0175', '100T0175', 25, 'SOURCE_METADATA'),
         ('100T0177', '100T0177', 26, 'SOURCE_METADATA'),
         ('100T0180', '100T0180', 27, 'SOURCE_METADATA'),
         ('100T0182', '100T0182', 28, 'SOURCE_METADATA'),
         ('100T0195', '100T0195', 29, 'SOURCE_METADATA'),
         ('100T0200', '100T0200', 30, 'SOURCE_METADATA'),
         ('100T0201', '100T0201', 31, 'SOURCE_METADATA'),
         ('100T0202', '100T0202', 32, 'SOURCE_METADATA'),
         ('100T0204', '100T0204', 33, 'SOURCE_METADATA'),
         ('100T0210', '100T0210', 34, 'SOURCE_METADATA'),
         ('100T0211', '100T0211', 35, 'SOURCE_METADATA'),
         ('100T0212', '100T0212', 36, 'SOURCE_METADATA'),
         ('100T0501', '100T0501', 37, 'SOURCE_METADATA'),
         ('100T0701', '100T0701', 38, 'SOURCE_METADATA'),
         ('100T0928', '100T0928', 39, 'SOURCE_METADATA'),
         ('101T1101', '101T1101', 40, 'SOURCE_METADATA'),
         ('105T0101', '105T0101', 41, 'SOURCE_METADATA'),
         ('105T0112', '105T0112', 42, 'SOURCE_METADATA'),
         ('105T0138', '105T0138', 43, 'SOURCE_METADATA'),
         ('105T0173', '105T0173', 44, 'SOURCE_METADATA'),
         ('105T0174', '105T0174', 45, 'SOURCE_METADATA'),
         ('124T0112', '124T0112', 46, 'SOURCE_METADATA'),
         ('140T0701', '140T0701', 47, 'SOURCE_METADATA'),
         ('150T0098', '150T0098', 48, 'SOURCE_METADATA'),
         ('150T0100', '150T0100', 49, 'SOURCE_METADATA'),
         ('150T0101', '150T0101', 50, 'SOURCE_METADATA'),
         ('150T0102', '150T0102', 51, 'SOURCE_METADATA'),
         ('150T0103', '150T0103', 52, 'SOURCE_METADATA'),
         ('150T0104', '150T0104', 53, 'SOURCE_METADATA'),
         ('150T0105', '150T0105', 54, 'SOURCE_METADATA'),
         ('150T0106', '150T0106', 55, 'SOURCE_METADATA'),
         ('150T0107', '150T0107', 56, 'SOURCE_METADATA'),
         ('150T0189', '150T0189', 57, 'SOURCE_METADATA'),
         ('150T0299', '150T0299', 58, 'SOURCE_METADATA'),
         ('150T0319', '150T0319', 59, 'SOURCE_METADATA'),
         ('150T0390', '150T0390', 60, 'SOURCE_METADATA'),
         ('150T0402', '150T0402', 61, 'SOURCE_METADATA'),
         ('150T0404', '150T0404', 62, 'SOURCE_METADATA'),
         ('150T0701', '150T0701', 63, 'SOURCE_METADATA'),
         ('150T0702', '150T0702', 64, 'SOURCE_METADATA'),
         ('150T0703', '150T0703', 65, 'SOURCE_METADATA'),
         ('150T0704', '150T0704', 66, 'SOURCE_METADATA'),
         ('150T0705', '150T0705', 67, 'SOURCE_METADATA'),
         ('150T0708', '150T0708', 68, 'SOURCE_METADATA'),
         ('150T0727', '150T0727', 69, 'SOURCE_METADATA'),
         ('150T1149', '150T1149', 70, 'SOURCE_METADATA'),
         ('150T9401', '150T9401', 71, 'SOURCE_METADATA'),
         ('150T9402', '150T9402', 72, 'SOURCE_METADATA'),
         ('150T9403', '150T9403', 73, 'SOURCE_METADATA'),
         ('150T9404', '150T9404', 74, 'SOURCE_METADATA'),
         ('150T9405', '150T9405', 75, 'SOURCE_METADATA'),
         ('150T9406', '150T9406', 76, 'SOURCE_METADATA'),
         ('150T9407', '150T9407', 77, 'SOURCE_METADATA'),
         ('150T9408', '150T9408', 78, 'SOURCE_METADATA'),
         ('150T9410', '150T9410', 79, 'SOURCE_METADATA'),
         ('150T9411', '150T9411', 80, 'SOURCE_METADATA'),
         ('150T9412', '150T9412', 81, 'SOURCE_METADATA'),
         ('150T9413', '150T9413', 82, 'SOURCE_METADATA'),
         ('150T9414', '150T9414', 83, 'SOURCE_METADATA'),
         ('150T9416', '150T9416', 84, 'SOURCE_METADATA'),
         ('157T0100', '157T0100', 85, 'SOURCE_METADATA'),
         ('157T0173', '157T0173', 86, 'SOURCE_METADATA'),
         ('157T0501', '157T0501', 87, 'SOURCE_METADATA'),
         ('157T0801', '157T0801', 88, 'SOURCE_METADATA'),
         ('203T0138', '203T0138', 89, 'SOURCE_METADATA'),
         ('203T0173', '203T0173', 90, 'SOURCE_METADATA'),
         ('203T0174', '203T0174', 91, 'SOURCE_METADATA'),
         ('203T0199', '203T0199', 92, 'SOURCE_METADATA'),
         ('203T8101', '203T8101', 93, 'SOURCE_METADATA'),
         ('203T8119', '203T8119', 94, 'SOURCE_METADATA'),
         ('205T0016', '205T0016', 95, 'SOURCE_METADATA'),
         ('205T0101', '205T0101', 96, 'SOURCE_METADATA'),
         ('205T0102', '205T0102', 97, 'SOURCE_METADATA'),
         ('205T0103', '205T0103', 98, 'SOURCE_METADATA'),
         ('205T0104', '205T0104', 99, 'SOURCE_METADATA'),
         ('205T0105', '205T0105', 100, 'SOURCE_METADATA'),
         ('205T0106', '205T0106', 101, 'SOURCE_METADATA'),
         ('205T0744', '205T0744', 102, 'SOURCE_METADATA'),
         ('205T10021', '205T10021', 103, 'SOURCE_METADATA'),
         ('205T10121', '205T10121', 104, 'SOURCE_METADATA'),
         ('205T10221', '205T10221', 105, 'SOURCE_METADATA'),
         ('205T10321', '205T10321', 106, 'SOURCE_METADATA'),
         ('205T10421', '205T10421', 107, 'SOURCE_METADATA'),
         ('205T10521', '205T10521', 108, 'SOURCE_METADATA'),
         ('205T10621', '205T10621', 109, 'SOURCE_METADATA'),
         ('205T10721', '205T10721', 110, 'SOURCE_METADATA'),
         ('205T10821', '205T10821', 111, 'SOURCE_METADATA'),
         ('205T10921', '205T10921', 112, 'SOURCE_METADATA'),
         ('205T11021', '205T11021', 113, 'SOURCE_METADATA'),
         ('205T11121', '205T11121', 114, 'SOURCE_METADATA'),
         ('205T11321', '205T11321', 115, 'SOURCE_METADATA'),
         ('205T11421', '205T11421', 116, 'SOURCE_METADATA'),
         ('205T11521', '205T11521', 117, 'SOURCE_METADATA'),
         ('205T11621', '205T11621', 118, 'SOURCE_METADATA'),
         ('205T11721', '205T11721', 119, 'SOURCE_METADATA'),
         ('205T11821', '205T11821', 120, 'SOURCE_METADATA'),
         ('205T11921', '205T11921', 121, 'SOURCE_METADATA'),
         ('205T12421', '205T12421', 122, 'SOURCE_METADATA'),
         ('205T12521', '205T12521', 123, 'SOURCE_METADATA'),
         ('205T12621', '205T12621', 124, 'SOURCE_METADATA'),
         ('205T12721', '205T12721', 125, 'SOURCE_METADATA'),
         ('205T12821', '205T12821', 126, 'SOURCE_METADATA'),
         ('205T12921', '205T12921', 127, 'SOURCE_METADATA'),
         ('205T13021', '205T13021', 128, 'SOURCE_METADATA'),
         ('205T13121', '205T13121', 129, 'SOURCE_METADATA'),
         ('205T13221', '205T13221', 130, 'SOURCE_METADATA'),
         ('205T13621', '205T13621', 131, 'SOURCE_METADATA'),
         ('205T13721', '205T13721', 132, 'SOURCE_METADATA'),
         ('205T13821', '205T13821', 133, 'SOURCE_METADATA'),
         ('205T13921', '205T13921', 134, 'SOURCE_METADATA'),
         ('205T14021', '205T14021', 135, 'SOURCE_METADATA'),
         ('205T14321', '205T14321', 136, 'SOURCE_METADATA'),
         ('205T14421', '205T14421', 137, 'SOURCE_METADATA'),
         ('205T14521', '205T14521', 138, 'SOURCE_METADATA'),
         ('205T14621', '205T14621', 139, 'SOURCE_METADATA'),
         ('205T14721', '205T14721', 140, 'SOURCE_METADATA'),
         ('205T14921', '205T14921', 141, 'SOURCE_METADATA'),
         ('205T15021', '205T15021', 142, 'SOURCE_METADATA'),
         ('205T15121', '205T15121', 143, 'SOURCE_METADATA'),
         ('205T15221', '205T15221', 144, 'SOURCE_METADATA'),
         ('205T15321', '205T15321', 145, 'SOURCE_METADATA'),
         ('205T15421', '205T15421', 146, 'SOURCE_METADATA'),
         ('205T1821', '205T1821', 147, 'SOURCE_METADATA'),
         ('205T1921', '205T1921', 148, 'SOURCE_METADATA'),
         ('205T2021', '205T2021', 149, 'SOURCE_METADATA'),
         ('205T2121', '205T2121', 150, 'SOURCE_METADATA'),
         ('205T2255', '205T2255', 151, 'SOURCE_METADATA'),
         ('205T2301', '205T2301', 152, 'SOURCE_METADATA'),
         ('205T2401', '205T2401', 153, 'SOURCE_METADATA'),
         ('205T2421', '205T2421', 154, 'SOURCE_METADATA'),
         ('205T2521', '205T2521', 155, 'SOURCE_METADATA'),
         ('205T2752', '205T2752', 156, 'SOURCE_METADATA'),
         ('205T3401', '205T3401', 157, 'SOURCE_METADATA'),
         ('205T5521', '205T5521', 158, 'SOURCE_METADATA'),
         ('205T6319', '205T6319', 159, 'SOURCE_METADATA'),
         ('205T6521', '205T6521', 160, 'SOURCE_METADATA'),
         ('205T6721', '205T6721', 161, 'SOURCE_METADATA'),
         ('205T7321', '205T7321', 162, 'SOURCE_METADATA'),
         ('205T7521', '205T7521', 163, 'SOURCE_METADATA'),
         ('205T7721', '205T7721', 164, 'SOURCE_METADATA'),
         ('205T80121', '205T80121', 165, 'SOURCE_METADATA'),
         ('205T8021', '205T8021', 166, 'SOURCE_METADATA'),
         ('205T82321', '205T82321', 167, 'SOURCE_METADATA'),
         ('205T8621', '205T8621', 168, 'SOURCE_METADATA'),
         ('205T8821', '205T8821', 169, 'SOURCE_METADATA'),
         ('205T8921', '205T8921', 170, 'SOURCE_METADATA'),
         ('205T9021', '205T9021', 171, 'SOURCE_METADATA'),
         ('205T9121', '205T9121', 172, 'SOURCE_METADATA'),
         ('205T9321', '205T9321', 173, 'SOURCE_METADATA'),
         ('212T0107', '212T0107', 174, 'SOURCE_METADATA'),
         ('212T0138', '212T0138', 175, 'SOURCE_METADATA'),
         ('212T0174', '212T0174', 176, 'SOURCE_METADATA'),
         ('212T0401', '212T0401', 177, 'SOURCE_METADATA'),
         ('212T0402', '212T0402', 178, 'SOURCE_METADATA'),
         ('212T0403', '212T0403', 179, 'SOURCE_METADATA'),
         ('212T0405', '212T0405', 180, 'SOURCE_METADATA'),
         ('212T0409', '212T0409', 181, 'SOURCE_METADATA'),
         ('212T0444', '212T0444', 182, 'SOURCE_METADATA'),
         ('212T0489', '212T0489', 183, 'SOURCE_METADATA'),
         ('212T0701', '212T0701', 184, 'SOURCE_METADATA'),
         ('212T0703', '212T0703', 185, 'SOURCE_METADATA'),
         ('212T13801', '212T13801', 186, 'SOURCE_METADATA'),
         ('212T13802', '212T13802', 187, 'SOURCE_METADATA'),
         ('212T13803', '212T13803', 188, 'SOURCE_METADATA'),
         ('212T13805', '212T13805', 189, 'SOURCE_METADATA'),
         ('212T13807', '212T13807', 190, 'SOURCE_METADATA'),
         ('212T13810', '212T13810', 191, 'SOURCE_METADATA'),
         ('212T13850', '212T13850', 192, 'SOURCE_METADATA'),
         ('212T13899', '212T13899', 193, 'SOURCE_METADATA'),
         ('212T4999', '212T4999', 194, 'SOURCE_METADATA'),
         ('240T0016', '240T0016', 195, 'SOURCE_METADATA'),
         ('240T0102', '240T0102', 196, 'SOURCE_METADATA'),
         ('240T0103', '240T0103', 197, 'SOURCE_METADATA'),
         ('240T0104', '240T0104', 198, 'SOURCE_METADATA'),
         ('240T0105', '240T0105', 199, 'SOURCE_METADATA'),
         ('240T0106', '240T0106', 200, 'SOURCE_METADATA'),
         ('240T0199', '240T0199', 201, 'SOURCE_METADATA'),
         ('240T0301', '240T0301', 202, 'SOURCE_METADATA'),
         ('240T0302', '240T0302', 203, 'SOURCE_METADATA'),
         ('240T0303', '240T0303', 204, 'SOURCE_METADATA'),
         ('240T0304', '240T0304', 205, 'SOURCE_METADATA'),
         ('240T0305', '240T0305', 206, 'SOURCE_METADATA'),
         ('240T0306', '240T0306', 207, 'SOURCE_METADATA'),
         ('240T0307', '240T0307', 208, 'SOURCE_METADATA'),
         ('240T0308', '240T0308', 209, 'SOURCE_METADATA'),
         ('240T0309', '240T0309', 210, 'SOURCE_METADATA'),
         ('240T0321', '240T0321', 211, 'SOURCE_METADATA'),
         ('240T0361', '240T0361', 212, 'SOURCE_METADATA'),
         ('240T0401', '240T0401', 213, 'SOURCE_METADATA'),
         ('240T0402', '240T0402', 214, 'SOURCE_METADATA'),
         ('240T0403', '240T0403', 215, 'SOURCE_METADATA'),
         ('240T0404', '240T0404', 216, 'SOURCE_METADATA'),
         ('240T0405', '240T0405', 217, 'SOURCE_METADATA'),
         ('240T0406', '240T0406', 218, 'SOURCE_METADATA'),
         ('240T0407', '240T0407', 219, 'SOURCE_METADATA'),
         ('240T0408', '240T0408', 220, 'SOURCE_METADATA'),
         ('240T0409', '240T0409', 221, 'SOURCE_METADATA'),
         ('240T0410', '240T0410', 222, 'SOURCE_METADATA'),
         ('240T0412', '240T0412', 223, 'SOURCE_METADATA'),
         ('240T0413', '240T0413', 224, 'SOURCE_METADATA'),
         ('240T0702', '240T0702', 225, 'SOURCE_METADATA'),
         ('240T0722', '240T0722', 226, 'SOURCE_METADATA'),
         ('240T0744', '240T0744', 227, 'SOURCE_METADATA'),
         ('240T10021', '240T10021', 228, 'SOURCE_METADATA'),
         ('240T10121', '240T10121', 229, 'SOURCE_METADATA'),
         ('240T10221', '240T10221', 230, 'SOURCE_METADATA'),
         ('240T10321', '240T10321', 231, 'SOURCE_METADATA'),
         ('240T10421', '240T10421', 232, 'SOURCE_METADATA'),
         ('240T10521', '240T10521', 233, 'SOURCE_METADATA'),
         ('240T10621', '240T10621', 234, 'SOURCE_METADATA'),
         ('240T10721', '240T10721', 235, 'SOURCE_METADATA'),
         ('240T10821', '240T10821', 236, 'SOURCE_METADATA'),
         ('240T10921', '240T10921', 237, 'SOURCE_METADATA'),
         ('240T11021', '240T11021', 238, 'SOURCE_METADATA'),
         ('240T11121', '240T11121', 239, 'SOURCE_METADATA'),
         ('240T11321', '240T11321', 240, 'SOURCE_METADATA'),
         ('240T11421', '240T11421', 241, 'SOURCE_METADATA'),
         ('240T11521', '240T11521', 242, 'SOURCE_METADATA'),
         ('240T11621', '240T11621', 243, 'SOURCE_METADATA'),
         ('240T11721', '240T11721', 244, 'SOURCE_METADATA'),
         ('240T11821', '240T11821', 245, 'SOURCE_METADATA'),
         ('240T11921', '240T11921', 246, 'SOURCE_METADATA'),
         ('240T12421', '240T12421', 247, 'SOURCE_METADATA'),
         ('240T12521', '240T12521', 248, 'SOURCE_METADATA'),
         ('240T12621', '240T12621', 249, 'SOURCE_METADATA'),
         ('240T12721', '240T12721', 250, 'SOURCE_METADATA'),
         ('240T12821', '240T12821', 251, 'SOURCE_METADATA'),
         ('240T12921', '240T12921', 252, 'SOURCE_METADATA'),
         ('240T1302', '240T1302', 253, 'SOURCE_METADATA'),
         ('240T13021', '240T13021', 254, 'SOURCE_METADATA'),
         ('240T1306', '240T1306', 255, 'SOURCE_METADATA'),
         ('240T13121', '240T13121', 256, 'SOURCE_METADATA'),
         ('240T13221', '240T13221', 257, 'SOURCE_METADATA'),
         ('240T13621', '240T13621', 258, 'SOURCE_METADATA'),
         ('240T13721', '240T13721', 259, 'SOURCE_METADATA'),
         ('240T13821', '240T13821', 260, 'SOURCE_METADATA'),
         ('240T13921', '240T13921', 261, 'SOURCE_METADATA'),
         ('240T14021', '240T14021', 262, 'SOURCE_METADATA'),
         ('240T14321', '240T14321', 263, 'SOURCE_METADATA'),
         ('240T14421', '240T14421', 264, 'SOURCE_METADATA'),
         ('240T14521', '240T14521', 265, 'SOURCE_METADATA'),
         ('240T14621', '240T14621', 266, 'SOURCE_METADATA'),
         ('240T14721', '240T14721', 267, 'SOURCE_METADATA'),
         ('240T14921', '240T14921', 268, 'SOURCE_METADATA'),
         ('240T1502', '240T1502', 269, 'SOURCE_METADATA'),
         ('240T15021', '240T15021', 270, 'SOURCE_METADATA'),
         ('240T15121', '240T15121', 271, 'SOURCE_METADATA'),
         ('240T15221', '240T15221', 272, 'SOURCE_METADATA'),
         ('240T15321', '240T15321', 273, 'SOURCE_METADATA'),
         ('240T15421', '240T15421', 274, 'SOURCE_METADATA'),
         ('240T1821', '240T1821', 275, 'SOURCE_METADATA'),
         ('240T1921', '240T1921', 276, 'SOURCE_METADATA'),
         ('240T2021', '240T2021', 277, 'SOURCE_METADATA'),
         ('240T2121', '240T2121', 278, 'SOURCE_METADATA'),
         ('240T2255', '240T2255', 279, 'SOURCE_METADATA'),
         ('240T2301', '240T2301', 280, 'SOURCE_METADATA'),
         ('240T2401', '240T2401', 281, 'SOURCE_METADATA'),
         ('240T2421', '240T2421', 282, 'SOURCE_METADATA'),
         ('240T2521', '240T2521', 283, 'SOURCE_METADATA'),
         ('240T2752', '240T2752', 284, 'SOURCE_METADATA'),
         ('240T3401', '240T3401', 285, 'SOURCE_METADATA'),
         ('240T5521', '240T5521', 286, 'SOURCE_METADATA'),
         ('240T6319', '240T6319', 287, 'SOURCE_METADATA'),
         ('240T6521', '240T6521', 288, 'SOURCE_METADATA'),
         ('240T6721', '240T6721', 289, 'SOURCE_METADATA'),
         ('240T7321', '240T7321', 290, 'SOURCE_METADATA'),
         ('240T7521', '240T7521', 291, 'SOURCE_METADATA'),
         ('240T7721', '240T7721', 292, 'SOURCE_METADATA'),
         ('240T80121', '240T80121', 293, 'SOURCE_METADATA'),
         ('240T8021', '240T8021', 294, 'SOURCE_METADATA'),
         ('240T8101', '240T8101', 295, 'SOURCE_METADATA'),
         ('240T8119', '240T8119', 296, 'SOURCE_METADATA'),
         ('240T82321', '240T82321', 297, 'SOURCE_METADATA'),
         ('240T8621', '240T8621', 298, 'SOURCE_METADATA'),
         ('240T8821', '240T8821', 299, 'SOURCE_METADATA'),
         ('240T8921', '240T8921', 300, 'SOURCE_METADATA'),
         ('240T9021', '240T9021', 301, 'SOURCE_METADATA'),
         ('240T9121', '240T9121', 302, 'SOURCE_METADATA'),
         ('240T9321', '240T9321', 303, 'SOURCE_METADATA'),
         ('240T9501', '240T9501', 304, 'SOURCE_METADATA'),
         ('240TA0098', '240TA0098', 305, 'SOURCE_METADATA'),
         ('240TA0100', '240TA0100', 306, 'SOURCE_METADATA'),
         ('240TA0101', '240TA0101', 307, 'SOURCE_METADATA'),
         ('240TA0102', '240TA0102', 308, 'SOURCE_METADATA'),
         ('240TA0103', '240TA0103', 309, 'SOURCE_METADATA'),
         ('240TA0104', '240TA0104', 310, 'SOURCE_METADATA'),
         ('240TA0105', '240TA0105', 311, 'SOURCE_METADATA'),
         ('240TA0106', '240TA0106', 312, 'SOURCE_METADATA'),
         ('240TA0107', '240TA0107', 313, 'SOURCE_METADATA'),
         ('240TA0189', '240TA0189', 314, 'SOURCE_METADATA'),
         ('240TA0206', '240TA0206', 315, 'SOURCE_METADATA'),
         ('240TA0299', '240TA0299', 316, 'SOURCE_METADATA'),
         ('240TA0319', '240TA0319', 317, 'SOURCE_METADATA'),
         ('240TA0390', '240TA0390', 318, 'SOURCE_METADATA'),
         ('240TA0402', '240TA0402', 319, 'SOURCE_METADATA'),
         ('240TA0404', '240TA0404', 320, 'SOURCE_METADATA'),
         ('240TA0701', '240TA0701', 321, 'SOURCE_METADATA'),
         ('240TA0702', '240TA0702', 322, 'SOURCE_METADATA'),
         ('240TA0703', '240TA0703', 323, 'SOURCE_METADATA'),
         ('240TA0704', '240TA0704', 324, 'SOURCE_METADATA'),
         ('240TA0705', '240TA0705', 325, 'SOURCE_METADATA'),
         ('240TA0708', '240TA0708', 326, 'SOURCE_METADATA'),
         ('240TA0727', '240TA0727', 327, 'SOURCE_METADATA'),
         ('240TA1149', '240TA1149', 328, 'SOURCE_METADATA'),
         ('240TA9401', '240TA9401', 329, 'SOURCE_METADATA'),
         ('240TA9402', '240TA9402', 330, 'SOURCE_METADATA'),
         ('240TA9403', '240TA9403', 331, 'SOURCE_METADATA'),
         ('240TA9404', '240TA9404', 332, 'SOURCE_METADATA'),
         ('240TA9405', '240TA9405', 333, 'SOURCE_METADATA'),
         ('240TA9406', '240TA9406', 334, 'SOURCE_METADATA'),
         ('240TA9407', '240TA9407', 335, 'SOURCE_METADATA'),
         ('240TA9408', '240TA9408', 336, 'SOURCE_METADATA'),
         ('240TA9410', '240TA9410', 337, 'SOURCE_METADATA'),
         ('240TA9411', '240TA9411', 338, 'SOURCE_METADATA'),
         ('240TA9412', '240TA9412', 339, 'SOURCE_METADATA'),
         ('240TA9413', '240TA9413', 340, 'SOURCE_METADATA'),
         ('240TA9414', '240TA9414', 341, 'SOURCE_METADATA'),
         ('240TA9416', '240TA9416', 342, 'SOURCE_METADATA'),
         ('240TC0180', '240TC0180', 343, 'SOURCE_METADATA'),
         ('240TC0201', '240TC0201', 344, 'SOURCE_METADATA'),
         ('240TC0202', '240TC0202', 345, 'SOURCE_METADATA'),
         ('240TC0203', '240TC0203', 346, 'SOURCE_METADATA'),
         ('240TC0204', '240TC0204', 347, 'SOURCE_METADATA'),
         ('240TC0205', '240TC0205', 348, 'SOURCE_METADATA'),
         ('240TC0206', '240TC0206', 349, 'SOURCE_METADATA'),
         ('240TC0207', '240TC0207', 350, 'SOURCE_METADATA'),
         ('240TC0208', '240TC0208', 351, 'SOURCE_METADATA'),
         ('240TC0209', '240TC0209', 352, 'SOURCE_METADATA'),
         ('240TC0210', '240TC0210', 353, 'SOURCE_METADATA'),
         ('240TC0211', '240TC0211', 354, 'SOURCE_METADATA'),
         ('240TC0212', '240TC0212', 355, 'SOURCE_METADATA'),
         ('240TC0213', '240TC0213', 356, 'SOURCE_METADATA'),
         ('240TC8101', '240TC8101', 357, 'SOURCE_METADATA'),
         ('240TC9511', '240TC9511', 358, 'SOURCE_METADATA'),
         ('240TC9512', '240TC9512', 359, 'SOURCE_METADATA'),
         ('240TC9514', '240TC9514', 360, 'SOURCE_METADATA'),
         ('240TC9516', '240TC9516', 361, 'SOURCE_METADATA'),
         ('240TC9519', '240TC9519', 362, 'SOURCE_METADATA'),
         ('240TC9531', '240TC9531', 363, 'SOURCE_METADATA'),
         ('240TC9534', '240TC9534', 364, 'SOURCE_METADATA'),
         ('240TC9535', '240TC9535', 365, 'SOURCE_METADATA'),
         ('240TC9536', '240TC9536', 366, 'SOURCE_METADATA'),
         ('240TC9537', '240TC9537', 367, 'SOURCE_METADATA'),
         ('240TC9538', '240TC9538', 368, 'SOURCE_METADATA'),
         ('240TC9539', '240TC9539', 369, 'SOURCE_METADATA'),
         ('240TC9540', '240TC9540', 370, 'SOURCE_METADATA'),
         ('240TC9541', '240TC9541', 371, 'SOURCE_METADATA'),
         ('240TC9544', '240TC9544', 372, 'SOURCE_METADATA'),
         ('240TC9545', '240TC9545', 373, 'SOURCE_METADATA'),
         ('240TC9547', '240TC9547', 374, 'SOURCE_METADATA'),
         ('260T0601', '260T0601', 375, 'SOURCE_METADATA'),
         ('266T0137', '266T0137', 376, 'SOURCE_METADATA'),
         ('266T0173', '266T0173', 377, 'SOURCE_METADATA'),
         ('266T0174', '266T0174', 378, 'SOURCE_METADATA'),
         ('266T0175', '266T0175', 379, 'SOURCE_METADATA'),
         ('266T0501', '266T0501', 380, 'SOURCE_METADATA'),
         ('266T0601', '266T0601', 381, 'SOURCE_METADATA'),
         ('450T4519', '450T4519', 382, 'SOURCE_METADATA'),
         ('450T4520', '450T4520', 383, 'SOURCE_METADATA'),
         ('503T0001', '503T0001', 384, 'SOURCE_METADATA'),
         ('503T0100', '503T0100', 385, 'SOURCE_METADATA'),
         ('503T0102', '503T0102', 386, 'SOURCE_METADATA'),
         ('503T0108', '503T0108', 387, 'SOURCE_METADATA'),
         ('503T0127', '503T0127', 388, 'SOURCE_METADATA'),
         ('503T0133', '503T0133', 389, 'SOURCE_METADATA'),
         ('503T0138', '503T0138', 390, 'SOURCE_METADATA'),
         ('503T0173', '503T0173', 391, 'SOURCE_METADATA'),
         ('503T0174', '503T0174', 392, 'SOURCE_METADATA'),
         ('503T0506', '503T0506', 393, 'SOURCE_METADATA'),
         ('503T0701', '503T0701', 394, 'SOURCE_METADATA'),
         ('503T0702', '503T0702', 395, 'SOURCE_METADATA'),
         ('503T0704', '503T0704', 396, 'SOURCE_METADATA'),
         ('503T0705', '503T0705', 397, 'SOURCE_METADATA'),
         ('503T0708', '503T0708', 398, 'SOURCE_METADATA'),
         ('503T07100', '503T07100', 399, 'SOURCE_METADATA'),
         ('503T0718', '503T0718', 400, 'SOURCE_METADATA'),
         ('503T0719', '503T0719', 401, 'SOURCE_METADATA'),
         ('503T0720', '503T0720', 402, 'SOURCE_METADATA'),
         ('503T0721', '503T0721', 403, 'SOURCE_METADATA'),
         ('503T0724', '503T0724', 404, 'SOURCE_METADATA'),
         ('503T0725', '503T0725', 405, 'SOURCE_METADATA'),
         ('503T0726', '503T0726', 406, 'SOURCE_METADATA'),
         ('503T0727', '503T0727', 407, 'SOURCE_METADATA'),
         ('503T0735', '503T0735', 408, 'SOURCE_METADATA'),
         ('503T0736', '503T0736', 409, 'SOURCE_METADATA'),
         ('503T0738', '503T0738', 410, 'SOURCE_METADATA'),
         ('503T0749', '503T0749', 411, 'SOURCE_METADATA'),
         ('503T0788', '503T0788', 412, 'SOURCE_METADATA'),
         ('503T1000', '503T1000', 413, 'SOURCE_METADATA'),
         ('503T2920', '503T2920', 414, 'SOURCE_METADATA'),
         ('503T3025', '503T3025', 415, 'SOURCE_METADATA'),
         ('503T4208', '503T4208', 416, 'SOURCE_METADATA'),
         ('503T4220', '503T4220', 417, 'SOURCE_METADATA'),
         ('503T6408', '503T6408', 418, 'SOURCE_METADATA'),
         ('503T6420', '503T6420', 419, 'SOURCE_METADATA'),
         ('503T6608', '503T6608', 420, 'SOURCE_METADATA'),
         ('503T6620', '503T6620', 421, 'SOURCE_METADATA'),
         ('503T6808', '503T6808', 422, 'SOURCE_METADATA'),
         ('503T6820', '503T6820', 423, 'SOURCE_METADATA'),
         ('503T6908', '503T6908', 424, 'SOURCE_METADATA'),
         ('503T6920', '503T6920', 425, 'SOURCE_METADATA'),
         ('503T7008', '503T7008', 426, 'SOURCE_METADATA'),
         ('503T7020', '503T7020', 427, 'SOURCE_METADATA'),
         ('506T0102', '506T0102', 428, 'SOURCE_METADATA'),
         ('506T0735', '506T0735', 429, 'SOURCE_METADATA'),
         ('506T1000', '506T1000', 430, 'SOURCE_METADATA'),
         ('506T2000', '506T2000', 431, 'SOURCE_METADATA'),
         ('507T6969', '507T6969', 432, 'SOURCE_METADATA'),
         ('508T0101', '508T0101', 433, 'SOURCE_METADATA'),
         ('508T0102', '508T0102', 434, 'SOURCE_METADATA'),
         ('520T0401', '520T0401', 435, 'SOURCE_METADATA'),
         ('520T0402', '520T0402', 436, 'SOURCE_METADATA'),
         ('520T0403', '520T0403', 437, 'SOURCE_METADATA'),
         ('520T0405', '520T0405', 438, 'SOURCE_METADATA'),
         ('520T0409', '520T0409', 439, 'SOURCE_METADATA'),
         ('520T0444', '520T0444', 440, 'SOURCE_METADATA'),
         ('520T0489', '520T0489', 441, 'SOURCE_METADATA'),
         ('520T13801', '520T13801', 442, 'SOURCE_METADATA'),
         ('520T13802', '520T13802', 443, 'SOURCE_METADATA'),
         ('520T13803', '520T13803', 444, 'SOURCE_METADATA'),
         ('520T13805', '520T13805', 445, 'SOURCE_METADATA'),
         ('520T13807', '520T13807', 446, 'SOURCE_METADATA'),
         ('520T13810', '520T13810', 447, 'SOURCE_METADATA'),
         ('520T13850', '520T13850', 448, 'SOURCE_METADATA'),
         ('520T13899', '520T13899', 449, 'SOURCE_METADATA'),
         ('520T4999', '520T4999', 450, 'SOURCE_METADATA'),
         ('561T0101', '561T0101', 451, 'SOURCE_METADATA'),
         ('561T0112', '561T0112', 452, 'SOURCE_METADATA'),
         ('561T0173', '561T0173', 453, 'SOURCE_METADATA'),
         ('561T0174', '561T0174', 454, 'SOURCE_METADATA'),
         ('562T0101', '562T0101', 455, 'SOURCE_METADATA'),
         ('566T0112', '566T0112', 456, 'SOURCE_METADATA'),
         ('566T0174', '566T0174', 457, 'SOURCE_METADATA'),
         ('566T0199', '566T0199', 458, 'SOURCE_METADATA'),
         ('567T0101', '567T0101', 459, 'SOURCE_METADATA'),
         ('567T0112', '567T0112', 460, 'SOURCE_METADATA'),
         ('567T0174', '567T0174', 461, 'SOURCE_METADATA'),
         ('567T0199', '567T0199', 462, 'SOURCE_METADATA'),
         ('570T0138', '570T0138', 463, 'SOURCE_METADATA'),
         ('570T0173', '570T0173', 464, 'SOURCE_METADATA'),
         ('570T0174', '570T0174', 465, 'SOURCE_METADATA'),
         ('570T0175', '570T0175', 466, 'SOURCE_METADATA'),
         ('751T0101', '751T0101', 467, 'SOURCE_METADATA'),
         ('751T0138', '751T0138', 468, 'SOURCE_METADATA'),
         ('752T0101', '752T0101', 469, 'SOURCE_METADATA'),
         ('754T0101', '754T0101', 470, 'SOURCE_METADATA'),
         ('754T0138', '754T0138', 471, 'SOURCE_METADATA'),
         ('772T0101', '772T0101', 472, 'SOURCE_METADATA'),
         ('774T0101', '774T0101', 473, 'SOURCE_METADATA'),
         ('810T0201', '810T0201', 474, 'SOURCE_METADATA'),
         ('810T0202', '810T0202', 475, 'SOURCE_METADATA'),
         ('810T0203', '810T0203', 476, 'SOURCE_METADATA'),
         ('810T0204', '810T0204', 477, 'SOURCE_METADATA'),
         ('810T0205', '810T0205', 478, 'SOURCE_METADATA'),
         ('810T0206', '810T0206', 479, 'SOURCE_METADATA'),
         ('810T0207', '810T0207', 480, 'SOURCE_METADATA'),
         ('810T0208', '810T0208', 481, 'SOURCE_METADATA'),
         ('810T0209', '810T0209', 482, 'SOURCE_METADATA'),
         ('810T0210', '810T0210', 483, 'SOURCE_METADATA'),
         ('810T0211', '810T0211', 484, 'SOURCE_METADATA'),
         ('810T0212', '810T0212', 485, 'SOURCE_METADATA'),
         ('810T0213', '810T0213', 486, 'SOURCE_METADATA'),
         ('810T8101', '810T8101', 487, 'SOURCE_METADATA'),
         ('810T9511', '810T9511', 488, 'SOURCE_METADATA'),
         ('810T9512', '810T9512', 489, 'SOURCE_METADATA'),
         ('810T9514', '810T9514', 490, 'SOURCE_METADATA'),
         ('810T9516', '810T9516', 491, 'SOURCE_METADATA'),
         ('810T9519', '810T9519', 492, 'SOURCE_METADATA'),
         ('810T9531', '810T9531', 493, 'SOURCE_METADATA'),
         ('810T9534', '810T9534', 494, 'SOURCE_METADATA'),
         ('810T9535', '810T9535', 495, 'SOURCE_METADATA'),
         ('810T9536', '810T9536', 496, 'SOURCE_METADATA'),
         ('810T9537', '810T9537', 497, 'SOURCE_METADATA'),
         ('810T9538', '810T9538', 498, 'SOURCE_METADATA'),
         ('810T9539', '810T9539', 499, 'SOURCE_METADATA'),
         ('810T9540', '810T9540', 500, 'SOURCE_METADATA'),
         ('810T9541', '810T9541', 501, 'SOURCE_METADATA'),
         ('810T9544', '810T9544', 502, 'SOURCE_METADATA'),
         ('810T9545', '810T9545', 503, 'SOURCE_METADATA'),
         ('810T9547', '810T9547', 504, 'SOURCE_METADATA'),
         ('811T0301', '811T0301', 505, 'SOURCE_METADATA'),
         ('811T0302', '811T0302', 506, 'SOURCE_METADATA'),
         ('811T0303', '811T0303', 507, 'SOURCE_METADATA'),
         ('811T0304', '811T0304', 508, 'SOURCE_METADATA'),
         ('811T0305', '811T0305', 509, 'SOURCE_METADATA'),
         ('811T0306', '811T0306', 510, 'SOURCE_METADATA'),
         ('811T0307', '811T0307', 511, 'SOURCE_METADATA'),
         ('811T0308', '811T0308', 512, 'SOURCE_METADATA'),
         ('811T0309', '811T0309', 513, 'SOURCE_METADATA'),
         ('811T0321', '811T0321', 514, 'SOURCE_METADATA'),
         ('811T0361', '811T0361', 515, 'SOURCE_METADATA'),
         ('811T0401', '811T0401', 516, 'SOURCE_METADATA'),
         ('811T0402', '811T0402', 517, 'SOURCE_METADATA'),
         ('811T0403', '811T0403', 518, 'SOURCE_METADATA'),
         ('811T0404', '811T0404', 519, 'SOURCE_METADATA'),
         ('811T0405', '811T0405', 520, 'SOURCE_METADATA'),
         ('811T0406', '811T0406', 521, 'SOURCE_METADATA'),
         ('811T0407', '811T0407', 522, 'SOURCE_METADATA'),
         ('811T0408', '811T0408', 523, 'SOURCE_METADATA'),
         ('811T0409', '811T0409', 524, 'SOURCE_METADATA'),
         ('811T0410', '811T0410', 525, 'SOURCE_METADATA'),
         ('811T0412', '811T0412', 526, 'SOURCE_METADATA'),
         ('811T0413', '811T0413', 527, 'SOURCE_METADATA'),
         ('811T1302', '811T1302', 528, 'SOURCE_METADATA'),
         ('811T1306', '811T1306', 529, 'SOURCE_METADATA'),
         ('811T1502', '811T1502', 530, 'SOURCE_METADATA'),
         ('812T0722', '812T0722', 531, 'SOURCE_METADATA'),
         ('814T0199', '814T0199', 532, 'SOURCE_METADATA'),
         ('814T8101', '814T8101', 533, 'SOURCE_METADATA'),
         ('814T8119', '814T8119', 534, 'SOURCE_METADATA'),
         ('816T9501', '816T9501', 535, 'SOURCE_METADATA'),
         ('819T0199', '819T0199', 536, 'SOURCE_METADATA'),
         ('820T1101', '820T1101', 537, 'SOURCE_METADATA'),
         ('900T0172', '900T0172', 538, 'SOURCE_METADATA'),
         ('902T0112', '902T0112', 539, 'SOURCE_METADATA'),
         ('902T0138', '902T0138', 540, 'SOURCE_METADATA'),
         ('902T0173', '902T0173', 541, 'SOURCE_METADATA'),
         ('902T0174', '902T0174', 542, 'SOURCE_METADATA'),
         ('909T0110', '909T0110', 543, 'SOURCE_METADATA'),
         ('909T0113', '909T0113', 544, 'SOURCE_METADATA'),
         ('909T0114', '909T0114', 545, 'SOURCE_METADATA'),
         ('912T0101', '912T0101', 546, 'SOURCE_METADATA'),
         ('912T0102', '912T0102', 547, 'SOURCE_METADATA'),
         ('914T0101', '914T0101', 548, 'SOURCE_METADATA'),
         ('914T0112', '914T0112', 549, 'SOURCE_METADATA'),
         ('914T0138', '914T0138', 550, 'SOURCE_METADATA'),
         ('914T0173', '914T0173', 551, 'SOURCE_METADATA'),
         ('914T0174', '914T0174', 552, 'SOURCE_METADATA'),
         ('924T0112', '924T0112', 553, 'SOURCE_METADATA'),
         ('928T0101', '928T0101', 554, 'SOURCE_METADATA'),
         ('935T0101', '935T0101', 555, 'SOURCE_METADATA'),
         ('940T0112', '940T0112', 556, 'SOURCE_METADATA'),
         ('940T0173', '940T0173', 557, 'SOURCE_METADATA'),
         ('940T0174', '940T0174', 558, 'SOURCE_METADATA'),
         ('942T0112', '942T0112', 559, 'SOURCE_METADATA'),
         ('942T0114', '942T0114', 560, 'SOURCE_METADATA'),
         ('942T0138', '942T0138', 561, 'SOURCE_METADATA'),
         ('942T0173', '942T0173', 562, 'SOURCE_METADATA'),
         ('942T0174', '942T0174', 563, 'SOURCE_METADATA'),
         ('950T0112', '950T0112', 564, 'SOURCE_METADATA'),
         ('950T0173', '950T0173', 565, 'SOURCE_METADATA'),
         ('950T0174', '950T0174', 566, 'SOURCE_METADATA'),
         ('951T0112', '951T0112', 567, 'SOURCE_METADATA'),
         ('951T0138', '951T0138', 568, 'SOURCE_METADATA'),
         ('951T0173', '951T0173', 569, 'SOURCE_METADATA'),
         ('951T0174', '951T0174', 570, 'SOURCE_METADATA'),
         ('952T0112', '952T0112', 571, 'SOURCE_METADATA'),
         ('952T0173', '952T0173', 572, 'SOURCE_METADATA'),
         ('952T0174', '952T0174', 573, 'SOURCE_METADATA'),
         ('960T0112', '960T0112', 574, 'SOURCE_METADATA'),
         ('960T0138', '960T0138', 575, 'SOURCE_METADATA'),
         ('960T0173', '960T0173', 576, 'SOURCE_METADATA'),
         ('960T0174', '960T0174', 577, 'SOURCE_METADATA'),
         ('990T0110', '990T0110', 578, 'SOURCE_METADATA'),
         ('990T0173', '990T0173', 579, 'SOURCE_METADATA'),
         ('990T0174', '990T0174', 580, 'SOURCE_METADATA'),
         ('991T0101', '991T0101', 581, 'SOURCE_METADATA'),
         ('991T0173', '991T0173', 582, 'SOURCE_METADATA'),
         ('993T0101', '993T0101', 583, 'SOURCE_METADATA'),
         ('999T0110', '999T0110', 584, 'SOURCE_METADATA'),
         ('999T0113', '999T0113', 585, 'SOURCE_METADATA'),
         ('Gas y Energia', 'Gas y Energia', 586, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Center__c  (37 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Center__c',
     (VALUES
         ('Compras materias primas', 'Compras materias primas', 1, 'SOURCE_METADATA'),
         ('Compras menores', 'Compras menores', 2, 'SOURCE_METADATA'),
         ('Laboratorio', 'Laboratorio', 3, 'SOURCE_METADATA'),
         ('RRHH', 'RRHH', 4, 'SOURCE_METADATA'),
         ('Legales', 'Legales', 5, 'SOURCE_METADATA'),
         ('Mantenimiento', 'Mantenimiento', 6, 'SOURCE_METADATA'),
         ('Marketing', 'Marketing', 7, 'SOURCE_METADATA'),
         ('Administracion Compras menores', 'Administracion Compras menores', 8, 'SOURCE_METADATA'),
         ('Planta Compras menores', 'Planta Compras menores', 9, 'SOURCE_METADATA'),
         ('Importaciones materias primas', 'Importaciones materias primas', 10, 'SOURCE_METADATA'),
         ('Importaciones Gastos asociados', 'Importaciones Gastos asociados', 11, 'SOURCE_METADATA'),
         ('Tax', 'Tax', 12, 'SOURCE_METADATA'),
         ('GL-Trade Execution', 'GL-Trade Execution', 13, 'SOURCE_METADATA'),
         ('Canales Indirectos', 'Canales Indirectos', 14, 'SOURCE_METADATA'),
         ('Customer Service', 'Customer Service', 15, 'SOURCE_METADATA'),
         ('Dpto. Calidad y Regulatorio', 'Dpto. Calidad y Regulatorio', 16, 'SOURCE_METADATA'),
         ('Operaciones', 'Operaciones', 17, 'SOURCE_METADATA'),
         ('Strategic Sourcing', 'Strategic Sourcing', 18, 'SOURCE_METADATA'),
         ('Supply Chain', 'Supply Chain', 19, 'SOURCE_METADATA'),
         ('Servicios auxiliares', 'Servicios auxiliares', 20, 'SOURCE_METADATA'),
         ('Gerencia Comercial', 'Gerencia Comercial', 21, 'SOURCE_METADATA'),
         ('COF', 'COF', 22, 'SOURCE_METADATA'),
         ('RTR', 'RTR', 23, 'SOURCE_METADATA'),
         ('Gerencia', 'Gerencia', 24, 'SOURCE_METADATA'),
         ('Seguridad', 'Seguridad', 25, 'SOURCE_METADATA'),
         ('Enfermería', 'Enfermería', 26, 'SOURCE_METADATA'),
         ('Comercial coproducto - Compra maíz', 'Comercial coproducto - Compra maíz', 27, 'SOURCE_METADATA'),
         ('Logística - Lavadero y carga', 'Logística - Lavadero y carga', 28, 'SOURCE_METADATA'),
         ('Compras generales y almacenes', 'Compras generales y almacenes', 29, 'SOURCE_METADATA'),
         ('Mantenimiento mecánico', 'Mantenimiento mecánico', 30, 'SOURCE_METADATA'),
         ('Mantenimiento eléctrico', 'Mantenimiento eléctrico', 31, 'SOURCE_METADATA'),
         ('Refinería', 'Refinería', 32, 'SOURCE_METADATA'),
         ('Molienda - Silos - Almidones', 'Molienda - Silos - Almidones', 33, 'SOURCE_METADATA'),
         ('GL-Trade IMPO', 'GL-Trade IMPO', 34, 'SOURCE_METADATA'),
         ('Oficina técnica', 'Oficina técnica', 35, 'SOURCE_METADATA'),
         ('Ingeniería', 'Ingeniería', 36, 'SOURCE_METADATA'),
         ('GTOC', 'GTOC', 37, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Change_Process__c  (6 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Change_Process__c',
     (VALUES
         ('SOE Process', 'SOE Process', 1, 'SOURCE_METADATA'),
         ('Central Elevator Process', 'Central Elevator Process', 2, 'SOURCE_METADATA'),
         ('JDE Process', 'JDE Process', 3, 'SOURCE_METADATA'),
         ('PO Entry Process', 'PO Entry Process', 4, 'SOURCE_METADATA'),
         ('Glucovil Process', 'Glucovil Process', 5, 'SOURCE_METADATA'),
         ('Provimi Process', 'Provimi Process', 6, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Code_Type__c  (5 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Code_Type__c',
     (VALUES
         ('CAE', 'CAE', 1, 'SOURCE_METADATA'),
         ('CAI', 'CAI', 2, 'SOURCE_METADATA'),
         ('CESP', 'CESP', 3, 'SOURCE_METADATA'),
         ('CAEA', 'CAEA', 4, 'SOURCE_METADATA'),
         ('CONTROLADOR FISCAL', 'CONTROLADOR FISCAL', 5, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Country_Station__c  (47 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Country_Station__c',
     (VALUES
         ('9 de Julio', '9 de Julio', 1, 'SOURCE_METADATA'),
         ('ALCORTA', 'ALCORTA', 2, 'SOURCE_METADATA'),
         ('América', 'América', 3, 'SOURCE_METADATA'),
         ('ARIAS', 'ARIAS', 4, 'SOURCE_METADATA'),
         ('Arribeños', 'Arribeños', 5, 'SOURCE_METADATA'),
         ('Bandera', 'Bandera', 6, 'SOURCE_METADATA'),
         ('Bellville', 'Bellville', 7, 'SOURCE_METADATA'),
         ('Bolívar', 'Bolívar', 8, 'SOURCE_METADATA'),
         ('Bragado', 'Bragado', 9, 'SOURCE_METADATA'),
         ('Catriló', 'Catriló', 10, 'SOURCE_METADATA'),
         ('Colon', 'Colon', 11, 'SOURCE_METADATA'),
         ('CORONEL SUAREZ', 'CORONEL SUAREZ', 12, 'SOURCE_METADATA'),
         ('Corral de Bustos', 'Corral de Bustos', 13, 'SOURCE_METADATA'),
         ('Del Carril', 'Del Carril', 14, 'SOURCE_METADATA'),
         ('Diamante', 'Diamante', 15, 'SOURCE_METADATA'),
         ('Elevador Central', 'Elevador Central', 16, 'SOURCE_METADATA'),
         ('Frontera', 'Frontera', 17, 'SOURCE_METADATA'),
         ('General Pico', 'General Pico', 18, 'SOURCE_METADATA'),
         ('General Villegas', 'General Villegas', 19, 'SOURCE_METADATA'),
         ('Huinca Renanco', 'Huinca Renanco', 20, 'SOURCE_METADATA'),
         ('Inrriville', 'Inrriville', 21, 'SOURCE_METADATA'),
         ('J. CELMAN', 'J. CELMAN', 22, 'SOURCE_METADATA'),
         ('Jesus María', 'Jesus María', 23, 'SOURCE_METADATA'),
         ('Junín (y CC)', 'Junín (y CC)', 24, 'SOURCE_METADATA'),
         ('Justo Daract', 'Justo Daract', 25, 'SOURCE_METADATA'),
         ('Laboulaye', 'Laboulaye', 26, 'SOURCE_METADATA'),
         ('Larroude', 'Larroude', 27, 'SOURCE_METADATA'),
         ('Las Lajitas', 'Las Lajitas', 28, 'SOURCE_METADATA'),
         ('Lincoln', 'Lincoln', 29, 'SOURCE_METADATA'),
         ('Los Cisnes', 'Los Cisnes', 30, 'SOURCE_METADATA'),
         ('Los Toldos', 'Los Toldos', 31, 'SOURCE_METADATA'),
         ('Obispo Trejo', 'Obispo Trejo', 32, 'SOURCE_METADATA'),
         ('Paso de La Laguna', 'Paso de La Laguna', 33, 'SOURCE_METADATA'),
         ('Pehuajó', 'Pehuajó', 34, 'SOURCE_METADATA'),
         ('Pergamino', 'Pergamino', 35, 'SOURCE_METADATA'),
         ('Productos Especiales', 'Productos Especiales', 36, 'SOURCE_METADATA'),
         ('Quimili', 'Quimili', 37, 'SOURCE_METADATA'),
         ('Rio Cuarto', 'Rio Cuarto', 38, 'SOURCE_METADATA'),
         ('Rio Primero', 'Rio Primero', 39, 'SOURCE_METADATA'),
         ('Rojas', 'Rojas', 40, 'SOURCE_METADATA'),
         ('Rufino', 'Rufino', 41, 'SOURCE_METADATA'),
         ('Trenque Lauquen', 'Trenque Lauquen', 42, 'SOURCE_METADATA'),
         ('Vedia', 'Vedia', 43, 'SOURCE_METADATA'),
         ('Venado Tuerto', 'Venado Tuerto', 44, 'SOURCE_METADATA'),
         ('Vicuña Mackenna', 'Vicuña Mackenna', 45, 'SOURCE_METADATA'),
         ('Las Rosas', 'Las Rosas', 46, 'SOURCE_METADATA'),
         ('Rafaela', 'Rafaela', 47, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Destination__c  (26 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Destination__c',
     (VALUES
         ('Buenos Aires', 'Buenos Aires', 1, 'SOURCE_METADATA'),
         ('CAPITAL FEDERAL', 'CAPITAL FEDERAL', 2, 'SOURCE_METADATA'),
         ('Catamarca', 'Catamarca', 3, 'SOURCE_METADATA'),
         ('Chaco', 'Chaco', 4, 'SOURCE_METADATA'),
         ('Chubut', 'Chubut', 5, 'SOURCE_METADATA'),
         ('Córdoba', 'Córdoba', 6, 'SOURCE_METADATA'),
         ('Corrientes', 'Corrientes', 7, 'SOURCE_METADATA'),
         ('Entre Ríos', 'Entre Ríos', 8, 'SOURCE_METADATA'),
         ('Formosa', 'Formosa', 9, 'SOURCE_METADATA'),
         ('Jujuy', 'Jujuy', 10, 'SOURCE_METADATA'),
         ('La Pampa', 'La Pampa', 11, 'SOURCE_METADATA'),
         ('La Rioja', 'La Rioja', 12, 'SOURCE_METADATA'),
         ('Mendoza', 'Mendoza', 13, 'SOURCE_METADATA'),
         ('Misiones', 'Misiones', 14, 'SOURCE_METADATA'),
         ('Neuquén', 'Neuquén', 15, 'SOURCE_METADATA'),
         ('Río Negro', 'Río Negro', 16, 'SOURCE_METADATA'),
         ('Salta', 'Salta', 17, 'SOURCE_METADATA'),
         ('San Juan', 'San Juan', 18, 'SOURCE_METADATA'),
         ('San Luis', 'San Luis', 19, 'SOURCE_METADATA'),
         ('Santa Cruz', 'Santa Cruz', 20, 'SOURCE_METADATA'),
         ('Santa Fe', 'Santa Fe', 21, 'SOURCE_METADATA'),
         ('Santiago del Estero', 'Santiago del Estero', 22, 'SOURCE_METADATA'),
         ('Tierra del Fuego', 'Tierra del Fuego', 23, 'SOURCE_METADATA'),
         ('Tucumán', 'Tucumán', 24, 'SOURCE_METADATA'),
         ('Sin Retencion', 'Sin Retencion', 25, 'SOURCE_METADATA'),
         ('Sin retenciones', 'Sin retenciones', 26, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Doc_ajuste__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Doc_ajuste__c',
     (VALUES
         ('H8', 'H8', 1, 'SOURCE_METADATA'),
         ('W8', 'W8', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_DREI__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_DREI__c',
     (VALUES
         ('V.G.G.', 'V.G.G.', 1, 'SOURCE_METADATA'),
         ('PA', 'PA', 2, 'SOURCE_METADATA'),
         ('NOR (default)', 'NOR (default)', 3, 'SOURCE_METADATA'),
         ('APS', 'APS', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_GP_Stage__c  (31 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_GP_Stage__c',
     (VALUES
         ('Associated', 'Associated', 1, 'SOURCE_METADATA'),
         ('Converted', 'Converted', 2, 'SOURCE_METADATA'),
         ('None', 'None', 3, 'SOURCE_METADATA'),
         ('Payed', 'Payed', 4, 'SOURCE_METADATA'),
         ('Pending', 'Pending', 5, 'SOURCE_METADATA'),
         ('Pending for BU Admin Approval', 'Pending for BU Admin Approval', 6, 'SOURCE_METADATA'),
         ('Pending for BU Commercial Approval', 'Pending for BU Commercial Approval', 7, 'SOURCE_METADATA'),
         ('Pending for BU PlantSupervisor Approval', 'Pending for BU PlantSupervisor Approval', 8, 'SOURCE_METADATA'),
         ('Pending for Invoice Processing', 'Pending for Invoice Processing', 9, 'SOURCE_METADATA'),
         ('Pending with Commercial', 'Pending with Commercial', 10, 'SOURCE_METADATA'),
         ('Processed', 'Processed', 11, 'SOURCE_METADATA'),
         ('Rejected', 'Rejected', 12, 'SOURCE_METADATA'),
         ('Pending for PO Entry', 'Pending for PO Entry', 13, 'SOURCE_METADATA'),
         ('Re-Send', 'Re-Send', 14, 'SOURCE_METADATA'),
         ('Approval In JDE', 'Approval In JDE', 15, 'SOURCE_METADATA'),
         ('Withholding Confirmation', 'Withholding Confirmation', 16, 'SOURCE_METADATA'),
         ('Withholding Confirmed', 'Withholding Confirmed', 17, 'SOURCE_METADATA'),
         ('Error AFIP', 'Error AFIP', 18, 'SOURCE_METADATA'),
         ('Paid Pending of association', 'Paid Pending of association', 19, 'SOURCE_METADATA'),
         ('Payment without association', 'Payment without association', 20, 'SOURCE_METADATA'),
         ('Waiting for Scanning', 'Waiting for Scanning', 21, 'SOURCE_METADATA'),
         ('Manual AFIP', 'Manual AFIP', 22, 'SOURCE_METADATA'),
         ('Pending for Approval', 'Pending for Approval', 23, 'SOURCE_METADATA'),
         ('BOT Invoice capturing', 'BOT Invoice capturing', 24, 'SOURCE_METADATA'),
         ('Pending for BU Employee Approval', 'Pending for BU Employee Approval', 25, 'SOURCE_METADATA'),
         ('Pending for BU Approval', 'Pending for BU Approval', 26, 'SOURCE_METADATA'),
         ('BOT Scanning', 'BOT Scanning', 27, 'SOURCE_METADATA'),
         ('Facturas a pagar', 'Facturas a pagar', 28, 'SOURCE_METADATA'),
         ('X1 a liberar', 'X1 a liberar', 29, 'SOURCE_METADATA'),
         ('Generar O6', 'Generar O6', 30, 'SOURCE_METADATA'),
         ('Pendiente de aplicar', 'Pendiente de aplicar', 31, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Inst_Payment__c  (15 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Inst_Payment__c',
     (VALUES
         ('K', 'K', 1, 'SOURCE_METADATA'),
         ('P', 'P', 2, 'SOURCE_METADATA'),
         ('N', 'N', 3, 'SOURCE_METADATA'),
         ('F', 'F', 4, 'SOURCE_METADATA'),
         ('B', 'B', 5, 'SOURCE_METADATA'),
         ('C', 'C', 6, 'SOURCE_METADATA'),
         ('L', 'L', 7, 'SOURCE_METADATA'),
         ('4', '4', 8, 'SOURCE_METADATA'),
         ('G', 'G', 9, 'SOURCE_METADATA'),
         ('0 (cero)', '0 (cero)', 10, 'SOURCE_METADATA'),
         ('Q', 'Q', 11, 'SOURCE_METADATA'),
         ('9', '9', 12, 'SOURCE_METADATA'),
         ('H', 'H', 13, 'SOURCE_METADATA'),
         ('X', 'X', 14, 'SOURCE_METADATA'),
         ('M', 'M', 15, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Invoice_Type__c  (80 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Invoice_Type__c',
     (VALUES
         ('01-Factura Por Compras A', '01-Factura Por Compras A', 1, 'SOURCE_METADATA'),
         ('02-Nota De Debito Por Compras A', '02-Nota De Debito Por Compras A', 2, 'SOURCE_METADATA'),
         ('03-Nota De Crédito Por Compras A', '03-Nota De Crédito Por Compras A', 3, 'SOURCE_METADATA'),
         ('04-Recibo A', '04-Recibo A', 4, 'SOURCE_METADATA'),
         ('06-Factura B', '06-Factura B', 5, 'SOURCE_METADATA'),
         ('07-Nota De Debito B', '07-Nota De Debito B', 6, 'SOURCE_METADATA'),
         ('08-Nota De Crédito B', '08-Nota De Crédito B', 7, 'SOURCE_METADATA'),
         ('09-Recibo B', '09-Recibo B', 8, 'SOURCE_METADATA'),
         ('11-Factura Por Compras C', '11-Factura Por Compras C', 9, 'SOURCE_METADATA'),
         ('12-Nota de Debito por compras C', '12-Nota de Debito por compras C', 10, 'SOURCE_METADATA'),
         ('15-Recibo C', '15-Recibo C', 11, 'SOURCE_METADATA'),
         ('17-Liquidacion De Servicios Públicos - Clase A', '17-Liquidacion De Servicios Públicos - Clase A', 12, 'SOURCE_METADATA'),
         ('18-Liquidacion de Servicios Publicos - Clase B', '18-Liquidacion de Servicios Publicos - Clase B', 13, 'SOURCE_METADATA'),
         ('63-Liquidacion A', '63-Liquidacion A', 14, 'SOURCE_METADATA'),
         ('81-Factura- Controlador Fiscal', '81-Factura- Controlador Fiscal', 15, 'SOURCE_METADATA'),
         ('TICKET FACTURA “A”', 'TICKET FACTURA “A”', 16, 'SOURCE_METADATA'),
         ('82-Tique Factura B', '82-Tique Factura B', 17, 'SOURCE_METADATA'),
         ('84-Factura Serv. Públicos', '84-Factura Serv. Públicos', 18, 'SOURCE_METADATA'),
         ('Controlador Fiscal', 'Controlador Fiscal', 19, 'SOURCE_METADATA'),
         ('85-Nota Crédito Serv. Públicos', '85-Nota Crédito Serv. Públicos', 20, 'SOURCE_METADATA'),
         ('Controlador Fiscal', 'Controlador Fiscal', 21, 'SOURCE_METADATA'),
         ('86-Nota Debito Serv. Públicos', '86-Nota Debito Serv. Públicos', 22, 'SOURCE_METADATA'),
         ('Controlador Fiscal', 'Controlador Fiscal', 23, 'SOURCE_METADATA'),
         ('92-Nota De Debito A Emitida X Contr. Fiscal', '92-Nota De Debito A Emitida X Contr. Fiscal', 24, 'SOURCE_METADATA'),
         ('93-Nota De Crédito A Emitida X Contr. Fiscal', '93-Nota De Crédito A Emitida X Contr. Fiscal', 25, 'SOURCE_METADATA'),
         ('94-Nota De Debito B Emitida X Contr. Fiscal', '94-Nota De Debito B Emitida X Contr. Fiscal', 26, 'SOURCE_METADATA'),
         ('95-Nota De Crédito B Emitida X Contr. Fiscal', '95-Nota De Crédito B Emitida X Contr. Fiscal', 27, 'SOURCE_METADATA'),
         ('96-Factura A Emitida Por Controlador Fiscal', '96-Factura A Emitida Por Controlador Fiscal', 28, 'SOURCE_METADATA'),
         ('97-Factura B Emitida Por Controlador Fiscal', '97-Factura B Emitida Por Controlador Fiscal', 29, 'SOURCE_METADATA'),
         ('05 FACTURA “B”', '05 FACTURA “B”', 30, 'SOURCE_METADATA'),
         ('06 NOTA DE DÉBITO “B”', '06 NOTA DE DÉBITO “B”', 31, 'SOURCE_METADATA'),
         ('07 NOTA DE CRÉDITO “B”', '07 NOTA DE CRÉDITO “B”', 32, 'SOURCE_METADATA'),
         ('08 RECIBO “B”', '08 RECIBO “B”', 33, 'SOURCE_METADATA'),
         ('09 FACTURA “C”', '09 FACTURA “C”', 34, 'SOURCE_METADATA'),
         ('10 NOTA DE DÉBITO “C”', '10 NOTA DE DÉBITO “C”', 35, 'SOURCE_METADATA'),
         ('11 NOTA DE CRÉDITO “C”', '11 NOTA DE CRÉDITO “C”', 36, 'SOURCE_METADATA'),
         ('12 RECIBO “C”', '12 RECIBO “C”', 37, 'SOURCE_METADATA'),
         ('14 FACTURA DEL EXTERIOR (Aduana X)', '14 FACTURA DEL EXTERIOR (Aduana X)', 38, 'SOURCE_METADATA'),
         ('15 OTROS (X)', '15 OTROS (X)', 39, 'SOURCE_METADATA'),
         ('15 TICKET FACTURA “C”', '15 TICKET FACTURA “C”', 40, 'SOURCE_METADATA'),
         ('19 FACTURA DE EXPORTACIÓN “E”', '19 FACTURA DE EXPORTACIÓN “E”', 41, 'SOURCE_METADATA'),
         ('20 NOTA DE DÉBITO DE EXPORTACIÓN “E”', '20 NOTA DE DÉBITO DE EXPORTACIÓN “E”', 42, 'SOURCE_METADATA'),
         ('21 NOTA DE CRÉDITO DE EXPORTACIÓN “E”', '21 NOTA DE CRÉDITO DE EXPORTACIÓN “E”', 43, 'SOURCE_METADATA'),
         ('22 EXPORTACIÓN “E”', '22 EXPORTACIÓN “E”', 44, 'SOURCE_METADATA'),
         ('39 OTRO DOCUMENTO “A” que cumple RG1415', '39 OTRO DOCUMENTO “A” que cumple RG1415', 45, 'SOURCE_METADATA'),
         ('51 FACTURA “M”', '51 FACTURA “M”', 46, 'SOURCE_METADATA'),
         ('52 NOTA DE DÉBITO “M”', '52 NOTA DE DÉBITO “M”', 47, 'SOURCE_METADATA'),
         ('53 NOTA DE CRÉDITO “M”', '53 NOTA DE CRÉDITO “M”', 48, 'SOURCE_METADATA'),
         ('54 RECIBO “M”', '54 RECIBO “M”', 49, 'SOURCE_METADATA'),
         ('61 DOCUMENTO RETENCIÓN DE IMPUESTOS', '61 DOCUMENTO RETENCIÓN DE IMPUESTOS', 50, 'SOURCE_METADATA'),
         ('75 FACTURA DE SERVICIOS PÚBLICOS', '75 FACTURA DE SERVICIOS PÚBLICOS', 51, 'SOURCE_METADATA'),
         ('76 NOTA DE DÉBITO DE SERVICIOS PÚBLICOS', '76 NOTA DE DÉBITO DE SERVICIOS PÚBLICOS', 52, 'SOURCE_METADATA'),
         ('77 NOTA DE CRÉDITO DE SERVICIOS PÚBLICOS', '77 NOTA DE CRÉDITO DE SERVICIOS PÚBLICOS', 53, 'SOURCE_METADATA'),
         ('60-Cuentas de Venta y Liquido Producto A', '60-Cuentas de Venta y Liquido Producto A', 54, 'SOURCE_METADATA'),
         ('201-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) A', '201-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) A', 55, 'SOURCE_METADATA'),
         ('202-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) A', '202-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) A', 56, 'SOURCE_METADATA'),
         ('203-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) A', '203-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) A', 57, 'SOURCE_METADATA'),
         ('206-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) B', '206-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) B', 58, 'SOURCE_METADATA'),
         ('207-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) B', '207-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) B', 59, 'SOURCE_METADATA'),
         ('208-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) B', '208-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) B', 60, 'SOURCE_METADATA'),
         ('211-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) C', '211-FACTURA DE CRÉDITO ELECTRÓNICA MiPyMEs (FCE) C', 61, 'SOURCE_METADATA'),
         ('212-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) C', '212-NOTA DE DEBITO ELECTRÓNICA MiPyMEs (FCE) C', 62, 'SOURCE_METADATA'),
         ('213-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) C', '213-NOTA DE CREDITO ELECTRÓNICA MiPyMEs (FCE) C', 63, 'SOURCE_METADATA'),
         ('13-Nota de Credito por compras C', '13-Nota de Credito por compras C', 64, 'SOURCE_METADATA'),
         ('40 OTRO DOCUMENTO “B” que cumple RG1415', '40 OTRO DOCUMENTO “B” que cumple RG1415', 65, 'SOURCE_METADATA'),
         ('13 NOTA DE VENTA “A”', '13 NOTA DE VENTA “A”', 66, 'SOURCE_METADATA'),
         ('41 OUTRO DOCUMENTO “C” que cumple RG1415', '41 OUTRO DOCUMENTO “C” que cumple RG1415', 67, 'SOURCE_METADATA'),
         ('DI Documento Interno', 'DI Documento Interno', 68, 'SOURCE_METADATA'),
         ('80 Comprobante diario Z', '80 Comprobante diario Z', 69, 'SOURCE_METADATA'),
         ('87 Liq.de Serv.Públicos - Clase A', '87 Liq.de Serv.Públicos - Clase A', 70, 'SOURCE_METADATA'),
         ('88 Liq.de Serv.Públicos - Clase B', '88 Liq.de Serv.Públicos - Clase B', 71, 'SOURCE_METADATA'),
         ('109-Tique C', '109-Tique C', 72, 'SOURCE_METADATA'),
         ('111-Tique Factura C', '111-Tique Factura C', 73, 'SOURCE_METADATA'),
         ('112-Tique Nota de Credito A', '112-Tique Nota de Credito A', 74, 'SOURCE_METADATA'),
         ('113-Tique Nota de Credito B', '113-Tique Nota de Credito B', 75, 'SOURCE_METADATA'),
         ('115-Tique Nota de Debito A', '115-Tique Nota de Debito A', 76, 'SOURCE_METADATA'),
         ('116-Tique Nota de Debito B', '116-Tique Nota de Debito B', 77, 'SOURCE_METADATA'),
         ('37 NOTA DE CREDITO O EQUIVALENTE que cumple RG1415', '37 NOTA DE CREDITO O EQUIVALENTE que cumple RG1415', 78, 'SOURCE_METADATA'),
         ('38 NOTA DE DEBITO O EQUIVALENTE que cumple RG1415', '38 NOTA DE DEBITO O EQUIVALENTE que cumple RG1415', 79, 'SOURCE_METADATA'),
         ('57 OTRO DOCUMENTO “M“ que cumple RG1415', '57 OTRO DOCUMENTO “M“ que cumple RG1415', 80, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Order_Tyoe__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Order_Tyoe__c',
     (VALUES
         ('OP', 'OP', 1, 'SOURCE_METADATA'),
         ('ON', 'ON', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Origin__c  (25 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Origin__c',
     (VALUES
         ('Buenos Aires', 'Buenos Aires', 1, 'SOURCE_METADATA'),
         ('CAPITAL FEDERAL', 'CAPITAL FEDERAL', 2, 'SOURCE_METADATA'),
         ('Catamarca', 'Catamarca', 3, 'SOURCE_METADATA'),
         ('Chaco', 'Chaco', 4, 'SOURCE_METADATA'),
         ('Chubut', 'Chubut', 5, 'SOURCE_METADATA'),
         ('Córdoba', 'Córdoba', 6, 'SOURCE_METADATA'),
         ('Corrientes', 'Corrientes', 7, 'SOURCE_METADATA'),
         ('Entre Ríos', 'Entre Ríos', 8, 'SOURCE_METADATA'),
         ('Formosa', 'Formosa', 9, 'SOURCE_METADATA'),
         ('Jujuy', 'Jujuy', 10, 'SOURCE_METADATA'),
         ('La Pampa', 'La Pampa', 11, 'SOURCE_METADATA'),
         ('La Rioja', 'La Rioja', 12, 'SOURCE_METADATA'),
         ('Mendoza', 'Mendoza', 13, 'SOURCE_METADATA'),
         ('Misiones', 'Misiones', 14, 'SOURCE_METADATA'),
         ('Neuquén', 'Neuquén', 15, 'SOURCE_METADATA'),
         ('Río Negro', 'Río Negro', 16, 'SOURCE_METADATA'),
         ('Salta', 'Salta', 17, 'SOURCE_METADATA'),
         ('San Juan', 'San Juan', 18, 'SOURCE_METADATA'),
         ('San Luis', 'San Luis', 19, 'SOURCE_METADATA'),
         ('Santa Cruz', 'Santa Cruz', 20, 'SOURCE_METADATA'),
         ('Santa Fe', 'Santa Fe', 21, 'SOURCE_METADATA'),
         ('Santiago del Estero', 'Santiago del Estero', 22, 'SOURCE_METADATA'),
         ('Tierra del Fuego', 'Tierra del Fuego', 23, 'SOURCE_METADATA'),
         ('Tucumán', 'Tucumán', 24, 'SOURCE_METADATA'),
         ('Sin Retencion', 'Sin Retencion', 25, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Pending_reason__c  (37 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Pending_reason__c',
     (VALUES
         ('E1-Missing', 'E1-Missing', 1, 'SOURCE_METADATA'),
         ('Issues with- GR or Desc & Pack Slip', 'Issues with- GR or Desc & Pack Slip', 2, 'SOURCE_METADATA'),
         ('E2-Missing', 'E2-Missing', 3, 'SOURCE_METADATA'),
         ('Issues with- PO or Contract or WBS #', 'Issues with- PO or Contract or WBS #', 4, 'SOURCE_METADATA'),
         ('E3-Quantity Mismatch', 'E3-Quantity Mismatch', 5, 'SOURCE_METADATA'),
         ('E4-Price Mismatch', 'E4-Price Mismatch', 6, 'SOURCE_METADATA'),
         ('E5-Missing Service Entry', 'E5-Missing Service Entry', 7, 'SOURCE_METADATA'),
         ('E6-Invoice Awaiting Approval', 'E6-Invoice Awaiting Approval', 8, 'SOURCE_METADATA'),
         ('E7-Invoice needs Cost Code', 'E7-Invoice needs Cost Code', 9, 'SOURCE_METADATA'),
         ('E8-Invoice needs GL', 'E8-Invoice needs GL', 10, 'SOURCE_METADATA'),
         ('E9-Invalid', 'E9-Invalid', 11, 'SOURCE_METADATA'),
         ('Blocked:- Cost Centre or GL', 'Blocked:- Cost Centre or GL', 12, 'SOURCE_METADATA'),
         ('E10-Missing Credit Note', 'E10-Missing Credit Note', 13, 'SOURCE_METADATA'),
         ('Invoice', 'Invoice', 14, 'SOURCE_METADATA'),
         ('E11-Awaiting Block Release', 'E11-Awaiting Block Release', 15, 'SOURCE_METADATA'),
         ('E12-Missing Contact Name', 'E12-Missing Contact Name', 16, 'SOURCE_METADATA'),
         ('Location', 'Location', 17, 'SOURCE_METADATA'),
         ('E13-PO# not quoted on invoice', 'E13-PO# not quoted on invoice', 18, 'SOURCE_METADATA'),
         ('E14-Missing VAT # or Tax Code Issue', 'E14-Missing VAT # or Tax Code Issue', 19, 'SOURCE_METADATA'),
         ('E15-Error in Withholding Tax', 'E15-Error in Withholding Tax', 20, 'SOURCE_METADATA'),
         ('E16-Missing Bank Detail', 'E16-Missing Bank Detail', 21, 'SOURCE_METADATA'),
         ('E17-Missing Vendor Pay Term', 'E17-Missing Vendor Pay Term', 22, 'SOURCE_METADATA'),
         ('E18-Intercompany Pending -Invoice', 'E18-Intercompany Pending -Invoice', 23, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 24, 'SOURCE_METADATA'),
         ('E19-Currency Clarification', 'E19-Currency Clarification', 25, 'SOURCE_METADATA'),
         ('Currency Mismatch', 'Currency Mismatch', 26, 'SOURCE_METADATA'),
         ('E20-Vendor Creation', 'E20-Vendor Creation', 27, 'SOURCE_METADATA'),
         ('E21-Vendor Modification', 'E21-Vendor Modification', 28, 'SOURCE_METADATA'),
         ('Amendment', 'Amendment', 29, 'SOURCE_METADATA'),
         ('E22-System Interface Issues', 'E22-System Interface Issues', 30, 'SOURCE_METADATA'),
         ('E23-Invoice Received in Advance State', 'E23-Invoice Received in Advance State', 31, 'SOURCE_METADATA'),
         ('E24-Month end Invoice Posting hold', 'E24-Month end Invoice Posting hold', 32, 'SOURCE_METADATA'),
         ('E25-Missing Accrual info from BU', 'E25-Missing Accrual info from BU', 33, 'SOURCE_METADATA'),
         ('E26-Additional Carriage', 'E26-Additional Carriage', 34, 'SOURCE_METADATA'),
         ('Freight Charge', 'Freight Charge', 35, 'SOURCE_METADATA'),
         ('E27-Multiple Queries', 'E27-Multiple Queries', 36, 'SOURCE_METADATA'),
         ('E28-Invoice Address differs from PO Address', 'E28-Invoice Address differs from PO Address', 37, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Producto__c  (14 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Producto__c',
     (VALUES
         ('AGROQUIMICOS', 'AGROQUIMICOS', 1, 'SOURCE_METADATA'),
         ('ALIMENTOS BALANCEADOS', 'ALIMENTOS BALANCEADOS', 2, 'SOURCE_METADATA'),
         ('CEBADA', 'CEBADA', 3, 'SOURCE_METADATA'),
         ('FERTILIZANTES', 'FERTILIZANTES', 4, 'SOURCE_METADATA'),
         ('GAS OIL', 'GAS OIL', 5, 'SOURCE_METADATA'),
         ('MAIZ', 'MAIZ', 6, 'SOURCE_METADATA'),
         ('MAQUINARIAS', 'MAQUINARIAS', 7, 'SOURCE_METADATA'),
         ('SEMILLAS', 'SEMILLAS', 8, 'SOURCE_METADATA'),
         ('SEMILLAS FLINT', 'SEMILLAS FLINT', 9, 'SOURCE_METADATA'),
         ('SEMILLAS MAV', 'SEMILLAS MAV', 10, 'SOURCE_METADATA'),
         ('SOJA', 'SOJA', 11, 'SOURCE_METADATA'),
         ('SORGO', 'SORGO', 12, 'SOURCE_METADATA'),
         ('SUBPRODUCTOS', 'SUBPRODUCTOS', 13, 'SOURCE_METADATA'),
         ('TRIGO', 'TRIGO', 14, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Reject_reason__c  (18 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Reject_reason__c',
     (VALUES
         ('R1-Wrong Bill to Address', 'R1-Wrong Bill to Address', 1, 'SOURCE_METADATA'),
         ('R2-Incomplete Invoice', 'R2-Incomplete Invoice', 2, 'SOURCE_METADATA'),
         ('R3-Missing Invoice Number', 'R3-Missing Invoice Number', 3, 'SOURCE_METADATA'),
         ('R4-Missing Invoice Date', 'R4-Missing Invoice Date', 4, 'SOURCE_METADATA'),
         ('R5-Missing Invoice Total', 'R5-Missing Invoice Total', 5, 'SOURCE_METADATA'),
         ('R6-Missing Invoice Tax # or VAT Code', 'R6-Missing Invoice Tax # or VAT Code', 6, 'SOURCE_METADATA'),
         ('R7-Merged Invoice', 'R7-Merged Invoice', 7, 'SOURCE_METADATA'),
         ('Credit Note', 'Credit Note', 8, 'SOURCE_METADATA'),
         ('R8-Poor Quality Scanning', 'R8-Poor Quality Scanning', 9, 'SOURCE_METADATA'),
         ('R9-Non AP Document', 'R9-Non AP Document', 10, 'SOURCE_METADATA'),
         ('R10-Non AP Document- Vendor Reminder', 'R10-Non AP Document- Vendor Reminder', 11, 'SOURCE_METADATA'),
         ('Dunning', 'Dunning', 12, 'SOURCE_METADATA'),
         ('R11-Non AP Document- Vendor Statement', 'R11-Non AP Document- Vendor Statement', 13, 'SOURCE_METADATA'),
         ('R12-Hand Written Invoice Document', 'R12-Hand Written Invoice Document', 14, 'SOURCE_METADATA'),
         ('R13-Invoice Received in Editable format', 'R13-Invoice Received in Editable format', 15, 'SOURCE_METADATA'),
         ('R14-Missing Vendor Detail on Invoice', 'R14-Missing Vendor Detail on Invoice', 16, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 17, 'SOURCE_METADATA'),
         ('R15-Duplicate Invoice', 'R15-Duplicate Invoice', 18, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Status__c  (34 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Status__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Received', 'Received', 2, 'SOURCE_METADATA'),
         ('Rejected', 'Rejected', 3, 'SOURCE_METADATA'),
         ('Pending', 'Pending', 4, 'SOURCE_METADATA'),
         ('Approved by BU', 'Approved by BU', 5, 'SOURCE_METADATA'),
         ('Error AFIP', 'Error AFIP', 6, 'SOURCE_METADATA'),
         ('VIP Control', 'VIP Control', 7, 'SOURCE_METADATA'),
         ('Processed', 'Processed', 8, 'SOURCE_METADATA'),
         ('Converted', 'Converted', 9, 'SOURCE_METADATA'),
         ('Associated', 'Associated', 10, 'SOURCE_METADATA'),
         ('Payed', 'Payed', 11, 'SOURCE_METADATA'),
         ('Pre-Matching', 'Pre-Matching', 12, 'SOURCE_METADATA'),
         ('PO Ready to Charge', 'PO Ready to Charge', 13, 'SOURCE_METADATA'),
         ('Charged PO', 'Charged PO', 14, 'SOURCE_METADATA'),
         ('Re-Send', 'Re-Send', 15, 'SOURCE_METADATA'),
         ('Withholding Confirmation', 'Withholding Confirmation', 16, 'SOURCE_METADATA'),
         ('Approval In JDE', 'Approval In JDE', 17, 'SOURCE_METADATA'),
         ('Withholding Confirmed', 'Withholding Confirmed', 18, 'SOURCE_METADATA'),
         ('Invoice Ready to Match', 'Invoice Ready to Match', 19, 'SOURCE_METADATA'),
         ('Payment without association', 'Payment without association', 20, 'SOURCE_METADATA'),
         ('Paid Pending of association', 'Paid Pending of association', 21, 'SOURCE_METADATA'),
         ('Waiting for Scanning', 'Waiting for Scanning', 22, 'SOURCE_METADATA'),
         ('Manual AFIP', 'Manual AFIP', 23, 'SOURCE_METADATA'),
         ('Pending for Approval', 'Pending for Approval', 24, 'SOURCE_METADATA'),
         ('BOT Invoice capturing', 'BOT Invoice capturing', 25, 'SOURCE_METADATA'),
         ('Pending for BU Employee Approval', 'Pending for BU Employee Approval', 26, 'SOURCE_METADATA'),
         ('BOT Scanning', 'BOT Scanning', 27, 'SOURCE_METADATA'),
         ('Aprobaciones FTS', 'Aprobaciones FTS', 28, 'SOURCE_METADATA'),
         ('Aprobacion vouchers', 'Aprobacion vouchers', 29, 'SOURCE_METADATA'),
         ('Generar O6', 'Generar O6', 30, 'SOURCE_METADATA'),
         ('Pendiente de aplicar', 'Pendiente de aplicar', 31, 'SOURCE_METADATA'),
         ('Facturas a pagar', 'Facturas a pagar', 32, 'SOURCE_METADATA'),
         ('X1 a liberar', 'X1 a liberar', 33, 'SOURCE_METADATA'),
         ('Facturas a rechazar', 'Facturas a rechazar', 34, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-Invoice | BMCRF_Subprocess__c  (25 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-Invoice' AND p.sf_source_field_api_name = 'BMCRF_Subprocess__c',
     (VALUES
         ('LEGALES', 'LEGALES', 1, 'SOURCE_METADATA'),
         ('PROVEEDORES ESPECIALES', 'PROVEEDORES ESPECIALES', 2, 'SOURCE_METADATA'),
         ('CARGA OF', 'CARGA OF', 3, 'SOURCE_METADATA'),
         ('TRADE', 'TRADE', 4, 'SOURCE_METADATA'),
         ('DOCUMENTOS INTERNOS', 'DOCUMENTOS INTERNOS', 5, 'SOURCE_METADATA'),
         ('SERVICIOS DEL EXTERIOR', 'SERVICIOS DEL EXTERIOR', 6, 'SOURCE_METADATA'),
         ('FLETES', 'FLETES', 7, 'SOURCE_METADATA'),
         ('DIFERENCIA DE CAMBIO', 'DIFERENCIA DE CAMBIO', 8, 'SOURCE_METADATA'),
         ('SIF – FLETES', 'SIF – FLETES', 9, 'SOURCE_METADATA'),
         ('SEGUROS', 'SEGUROS', 10, 'SOURCE_METADATA'),
         ('AGENCIA MARITIMA', 'AGENCIA MARITIMA', 11, 'SOURCE_METADATA'),
         ('DESPACHOS', 'DESPACHOS', 12, 'SOURCE_METADATA'),
         ('LEGAJOS', 'LEGAJOS', 13, 'SOURCE_METADATA'),
         ('PE – Diferencia de cambio', 'PE – Diferencia de cambio', 14, 'SOURCE_METADATA'),
         ('Cargill Holding SAS', 'Cargill Holding SAS', 15, 'SOURCE_METADATA'),
         ('FTS', 'FTS', 16, 'SOURCE_METADATA'),
         ('Gravamenes', 'Gravamenes', 17, 'SOURCE_METADATA'),
         ('Estiba', 'Estiba', 18, 'SOURCE_METADATA'),
         ('Ingredientes', 'Ingredientes', 19, 'SOURCE_METADATA'),
         ('Sellados', 'Sellados', 20, 'SOURCE_METADATA'),
         ('Fundacion Cargill', 'Fundacion Cargill', 21, 'SOURCE_METADATA'),
         ('Servicios publicos', 'Servicios publicos', 22, 'SOURCE_METADATA'),
         ('Telefonia e Internet', 'Telefonia e Internet', 23, 'SOURCE_METADATA'),
         ('Randstad', 'Randstad', 24, 'SOURCE_METADATA'),
         ('Cia Varias', 'Cia Varias', 25, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- GP | GP-PO-Number | BMCRF_PO_Status__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'GP-PO-Number' AND p.sf_source_field_api_name = 'BMCRF_PO_Status__c',
     (VALUES
         ('Added', 'Added', 1, 'SOURCE_METADATA'),
         ('Approved', 'Approved', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('GP')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Configuration-Data | Operator__c  (5 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Configuration-Data' AND p.sf_source_field_api_name = 'Operator__c',
     (VALUES
         ('Equal to', 'Equal to', 1, 'SOURCE_METADATA'),
         ('Less than', 'Less than', 2, 'SOURCE_METADATA'),
         ('Greater than', 'Greater than', 3, 'SOURCE_METADATA'),
         ('Less than or equal to', 'Less than or equal to', 4, 'SOURCE_METADATA'),
         ('Greater than or equal to', 'Greater than or equal to', 5, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Configuration-Data | ROSPBU_Estado__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Configuration-Data' AND p.sf_source_field_api_name = 'ROSPBU_Estado__c',
     (VALUES
         ('Pending VIP', 'Pending VIP', 1, 'SOURCE_METADATA'),
         ('Indexing BU', 'Indexing BU', 2, 'SOURCE_METADATA'),
         ('Indexing', 'Indexing', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Configuration-Data | ROSPBU_From_Address_Type__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Configuration-Data' AND p.sf_source_field_api_name = 'ROSPBU_From_Address_Type__c',
     (VALUES
         ('Single Invoice Creation', 'Single Invoice Creation', 1, 'SOURCE_METADATA'),
         ('Multiple Invoice Creation', 'Multiple Invoice Creation', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Configuration-Data | ROSPBU_Subproceso__c  (10 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Configuration-Data' AND p.sf_source_field_api_name = 'ROSPBU_Subproceso__c',
     (VALUES
         ('Raw Material', 'Raw Material', 1, 'SOURCE_METADATA'),
         ('Indirect Spend', 'Indirect Spend', 2, 'SOURCE_METADATA'),
         ('TRPC', 'TRPC', 3, 'SOURCE_METADATA'),
         ('Freight', 'Freight', 4, 'SOURCE_METADATA'),
         ('Utilities', 'Utilities', 5, 'SOURCE_METADATA'),
         ('Admin', 'Admin', 6, 'SOURCE_METADATA'),
         ('Other', 'Other', 7, 'SOURCE_METADATA'),
         ('Insumos', 'Insumos', 8, 'SOURCE_METADATA'),
         ('PO', 'PO', 9, 'SOURCE_METADATA'),
         ('FTS', 'FTS', 10, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Configuration-Data | Type__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Configuration-Data' AND p.sf_source_field_api_name = 'Type__c',
     (VALUES
         ('Approver Data', 'Approver Data', 1, 'SOURCE_METADATA'),
         ('From Address', 'From Address', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Anticipo__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Anticipo__c',
     (VALUES
         ('Si', 'Si', 1, 'SOURCE_METADATA'),
         ('No', 'No', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Benef_Alternativo__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Benef_Alternativo__c',
     (VALUES
         ('Si', 'Si', 1, 'SOURCE_METADATA'),
         ('No', 'No', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Categoria_Excepcion__c  (39 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Categoria_Excepcion__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('E1-Missing', 'E1-Missing', 2, 'SOURCE_METADATA'),
         ('Issues with- GR or Desc & Pack Slip', 'Issues with- GR or Desc & Pack Slip', 3, 'SOURCE_METADATA'),
         ('E2-Missing', 'E2-Missing', 4, 'SOURCE_METADATA'),
         ('Issues with- PO or Contract or WBS #', 'Issues with- PO or Contract or WBS #', 5, 'SOURCE_METADATA'),
         ('E3-Quantity Mismatch', 'E3-Quantity Mismatch', 6, 'SOURCE_METADATA'),
         ('E4-Price Mismatch', 'E4-Price Mismatch', 7, 'SOURCE_METADATA'),
         ('E5-Missing Service Entry', 'E5-Missing Service Entry', 8, 'SOURCE_METADATA'),
         ('E6-Invoice Awaiting Approval', 'E6-Invoice Awaiting Approval', 9, 'SOURCE_METADATA'),
         ('E7-Invoice needs Cost Code', 'E7-Invoice needs Cost Code', 10, 'SOURCE_METADATA'),
         ('E8-Invoice needs GL', 'E8-Invoice needs GL', 11, 'SOURCE_METADATA'),
         ('E9-Invalid', 'E9-Invalid', 12, 'SOURCE_METADATA'),
         ('Blocked:- Cost Centre or GL', 'Blocked:- Cost Centre or GL', 13, 'SOURCE_METADATA'),
         ('E10-Missing Credit Note', 'E10-Missing Credit Note', 14, 'SOURCE_METADATA'),
         ('Invoice', 'Invoice', 15, 'SOURCE_METADATA'),
         ('E11-Awaiting Block Release', 'E11-Awaiting Block Release', 16, 'SOURCE_METADATA'),
         ('E12-Missing Contact Name', 'E12-Missing Contact Name', 17, 'SOURCE_METADATA'),
         ('Location', 'Location', 18, 'SOURCE_METADATA'),
         ('E13-PO# not quoted on invoice', 'E13-PO# not quoted on invoice', 19, 'SOURCE_METADATA'),
         ('E14-Missing VAT # or Tax Code Issue', 'E14-Missing VAT # or Tax Code Issue', 20, 'SOURCE_METADATA'),
         ('E15-Error in Withholding Tax', 'E15-Error in Withholding Tax', 21, 'SOURCE_METADATA'),
         ('E16-Missing Bank Detail', 'E16-Missing Bank Detail', 22, 'SOURCE_METADATA'),
         ('E17-Missing Vendor Pay Term', 'E17-Missing Vendor Pay Term', 23, 'SOURCE_METADATA'),
         ('E18-Intercompany Pending -Invoice', 'E18-Intercompany Pending -Invoice', 24, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 25, 'SOURCE_METADATA'),
         ('E19-Currency Clarification', 'E19-Currency Clarification', 26, 'SOURCE_METADATA'),
         ('Currency Mismatch', 'Currency Mismatch', 27, 'SOURCE_METADATA'),
         ('E20-Vendor Creation', 'E20-Vendor Creation', 28, 'SOURCE_METADATA'),
         ('E21-Vendor Modification', 'E21-Vendor Modification', 29, 'SOURCE_METADATA'),
         ('Amendment', 'Amendment', 30, 'SOURCE_METADATA'),
         ('E22-System Interface Issues', 'E22-System Interface Issues', 31, 'SOURCE_METADATA'),
         ('E23-Invoice Received in Advance State', 'E23-Invoice Received in Advance State', 32, 'SOURCE_METADATA'),
         ('E24-Month end Invoice Posting hold', 'E24-Month end Invoice Posting hold', 33, 'SOURCE_METADATA'),
         ('E25-Missing Accrual info from BU', 'E25-Missing Accrual info from BU', 34, 'SOURCE_METADATA'),
         ('E26-Additional Carriage', 'E26-Additional Carriage', 35, 'SOURCE_METADATA'),
         ('Freight Charge', 'Freight Charge', 36, 'SOURCE_METADATA'),
         ('E27-Multiple Queries', 'E27-Multiple Queries', 37, 'SOURCE_METADATA'),
         ('E28-Invoice Address differs from PO Address', 'E28-Invoice Address differs from PO Address', 38, 'SOURCE_METADATA'),
         ('Speed Release', 'Speed Release', 39, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Categoria_Rechazo__c  (19 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Categoria_Rechazo__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('R1-Wrong Bill to Address', 'R1-Wrong Bill to Address', 2, 'SOURCE_METADATA'),
         ('R2-Incomplete Invoice', 'R2-Incomplete Invoice', 3, 'SOURCE_METADATA'),
         ('R3-Missing Invoice Number', 'R3-Missing Invoice Number', 4, 'SOURCE_METADATA'),
         ('R4-Missing Invoice Date', 'R4-Missing Invoice Date', 5, 'SOURCE_METADATA'),
         ('R5-Missing Invoice Total', 'R5-Missing Invoice Total', 6, 'SOURCE_METADATA'),
         ('R6-Missing Invoice Tax # or VAT Code', 'R6-Missing Invoice Tax # or VAT Code', 7, 'SOURCE_METADATA'),
         ('R7-Merged Invoice', 'R7-Merged Invoice', 8, 'SOURCE_METADATA'),
         ('Credit Note', 'Credit Note', 9, 'SOURCE_METADATA'),
         ('R8-Poor Quality Scanning', 'R8-Poor Quality Scanning', 10, 'SOURCE_METADATA'),
         ('R9-Non AP Document', 'R9-Non AP Document', 11, 'SOURCE_METADATA'),
         ('R10-Non AP Document- Vendor Reminder', 'R10-Non AP Document- Vendor Reminder', 12, 'SOURCE_METADATA'),
         ('Dunning', 'Dunning', 13, 'SOURCE_METADATA'),
         ('R11-Non AP Document- Vendor Statement', 'R11-Non AP Document- Vendor Statement', 14, 'SOURCE_METADATA'),
         ('R12-Hand Written Invoice Document', 'R12-Hand Written Invoice Document', 15, 'SOURCE_METADATA'),
         ('R13-Invoice Received in Editable format', 'R13-Invoice Received in Editable format', 16, 'SOURCE_METADATA'),
         ('R14-Missing Vendor Detail on Invoice', 'R14-Missing Vendor Detail on Invoice', 17, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 18, 'SOURCE_METADATA'),
         ('R15-Duplicate Invoice', 'R15-Duplicate Invoice', 19, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_compania__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_compania__c',
     (VALUES
         ('CAI', 'CAI', 1, 'SOURCE_METADATA'),
         ('CAIT', 'CAIT', 2, 'SOURCE_METADATA'),
         ('CBOL', 'CBOL', 3, 'SOURCE_METADATA'),
         ('CAAS', 'CAAS', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Contiene_IVA__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Contiene_IVA__c',
     (VALUES
         ('Si', 'Si', 1, 'SOURCE_METADATA'),
         ('No', 'No', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Estado__c  (25 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Estado__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Indexing', 'Indexing', 2, 'SOURCE_METADATA'),
         ('Completed', 'Completed', 3, 'SOURCE_METADATA'),
         ('Pending VIP', 'Pending VIP', 4, 'SOURCE_METADATA'),
         ('Rejected', 'Rejected', 5, 'SOURCE_METADATA'),
         ('Pending OF Creation', 'Pending OF Creation', 6, 'SOURCE_METADATA'),
         ('Pending Exception', 'Pending Exception', 7, 'SOURCE_METADATA'),
         ('Pending Approval', 'Pending Approval', 8, 'SOURCE_METADATA'),
         ('Pending OF Approval', 'Pending OF Approval', 9, 'SOURCE_METADATA'),
         ('Pending Coding', 'Pending Coding', 10, 'SOURCE_METADATA'),
         ('Exception', 'Exception', 11, 'SOURCE_METADATA'),
         ('Pending Additional Approval', 'Pending Additional Approval', 12, 'SOURCE_METADATA'),
         ('Indexing BU', 'Indexing BU', 13, 'SOURCE_METADATA'),
         ('Received', 'Received', 14, 'SOURCE_METADATA'),
         ('Charged PO', 'Charged PO', 15, 'SOURCE_METADATA'),
         ('VIP Control', 'VIP Control', 16, 'SOURCE_METADATA'),
         ('Processed', 'Processed', 17, 'SOURCE_METADATA'),
         ('Rechazado', 'Rechazado', 18, 'SOURCE_METADATA'),
         ('Pending', 'Pending', 19, 'SOURCE_METADATA'),
         ('Pendiente Asociación', 'Pendiente Asociación', 20, 'SOURCE_METADATA'),
         ('Facturas a pagar', 'Facturas a pagar', 21, 'SOURCE_METADATA'),
         ('Pendiente AR', 'Pendiente AR', 22, 'SOURCE_METADATA'),
         ('Paid pending of asociation', 'Paid pending of asociation', 23, 'SOURCE_METADATA'),
         ('Payed', 'Payed', 24, 'SOURCE_METADATA'),
         ('Aprobacion FTS', 'Aprobacion FTS', 25, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Expiry_Days__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Expiry_Days__c',
     (VALUES
         ('30 Days', '30 Days', 1, 'SOURCE_METADATA'),
         ('21 Days', '21 Days', 2, 'SOURCE_METADATA'),
         ('15 Days', '15 Days', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Invoice_Sub_Type__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Invoice_Sub_Type__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Direct Voucher', 'Direct Voucher', 2, 'SOURCE_METADATA'),
         ('Financial Order', 'Financial Order', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Pais_de_destino__c  (21 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Pais_de_destino__c',
     (VALUES
         ('BOLIVIA', 'BOLIVIA', 1, 'SOURCE_METADATA'),
         ('BRAKE', 'BRAKE', 2, 'SOURCE_METADATA'),
         ('COLOMBIA', 'COLOMBIA', 3, 'SOURCE_METADATA'),
         ('COSTA RICA', 'COSTA RICA', 4, 'SOURCE_METADATA'),
         ('ECUADOR', 'ECUADOR', 5, 'SOURCE_METADATA'),
         ('GUATEMALA', 'GUATEMALA', 6, 'SOURCE_METADATA'),
         ('HAMBURG', 'HAMBURG', 7, 'SOURCE_METADATA'),
         ('HONDURAS', 'HONDURAS', 8, 'SOURCE_METADATA'),
         ('HOUSTON', 'HOUSTON', 9, 'SOURCE_METADATA'),
         ('MEXICO', 'MEXICO', 10, 'SOURCE_METADATA'),
         ('NEW ORLEANS', 'NEW ORLEANS', 11, 'SOURCE_METADATA'),
         ('NICARAGUA', 'NICARAGUA', 12, 'SOURCE_METADATA'),
         ('PERU', 'PERU', 13, 'SOURCE_METADATA'),
         ('PUERTO RICO', 'PUERTO RICO', 14, 'SOURCE_METADATA'),
         ('REPUBLICA DOMINICANA', 'REPUBLICA DOMINICANA', 15, 'SOURCE_METADATA'),
         ('ROTTERDAM', 'ROTTERDAM', 16, 'SOURCE_METADATA'),
         ('VANCOUVER', 'VANCOUVER', 17, 'SOURCE_METADATA'),
         ('VENEZUELA', 'VENEZUELA', 18, 'SOURCE_METADATA'),
         ('EL SALVADOR', 'EL SALVADOR', 19, 'SOURCE_METADATA'),
         ('ARGENTINA', 'ARGENTINA', 20, 'SOURCE_METADATA'),
         ('NONE', 'NONE', 21, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Source__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Source__c',
     (VALUES
         ('Manual', 'Manual', 1, 'SOURCE_METADATA'),
         ('Email', 'Email', 2, 'SOURCE_METADATA'),
         ('On Base', 'On Base', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Subproceso__c  (11 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Subproceso__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Raw Material', 'Raw Material', 2, 'SOURCE_METADATA'),
         ('Indirect Spend', 'Indirect Spend', 3, 'SOURCE_METADATA'),
         ('TRPC', 'TRPC', 4, 'SOURCE_METADATA'),
         ('Freight', 'Freight', 5, 'SOURCE_METADATA'),
         ('Utilities', 'Utilities', 6, 'SOURCE_METADATA'),
         ('Admin', 'Admin', 7, 'SOURCE_METADATA'),
         ('Other', 'Other', 8, 'SOURCE_METADATA'),
         ('Insumos', 'Insumos', 9, 'SOURCE_METADATA'),
         ('PO', 'PO', 10, 'SOURCE_METADATA'),
         ('FTS', 'FTS', 11, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Team__c  (7 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Team__c',
     (VALUES
         ('ROSPBU Indexing Team', 'ROSPBU Indexing Team', 1, 'SOURCE_METADATA'),
         ('ROSPBU Approver Team', 'ROSPBU Approver Team', 2, 'SOURCE_METADATA'),
         ('ROSPBU Exception Team', 'ROSPBU Exception Team', 3, 'SOURCE_METADATA'),
         ('ROSPBU Requisition Team', 'ROSPBU Requisition Team', 4, 'SOURCE_METADATA'),
         ('ROSPBU Super User', 'ROSPBU Super User', 5, 'SOURCE_METADATA'),
         ('ROSPBU VIP Team', 'ROSPBU VIP Team', 6, 'SOURCE_METADATA'),
         ('ROSPBU Indexing BU Team', 'ROSPBU Indexing BU Team', 7, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Tipo_de_documento__c  (15 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Tipo_de_documento__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Factura', 'Factura', 2, 'SOURCE_METADATA'),
         ('Nota de Débito', 'Nota de Débito', 3, 'SOURCE_METADATA'),
         ('Nota de Crédito', 'Nota de Crédito', 4, 'SOURCE_METADATA'),
         ('Despacho Importacion', 'Despacho Importacion', 5, 'SOURCE_METADATA'),
         ('Auto - Factura', 'Auto - Factura', 6, 'SOURCE_METADATA'),
         ('Boleta de Venta', 'Boleta de Venta', 7, 'SOURCE_METADATA'),
         ('Factura Exterior (Compras)', 'Factura Exterior (Compras)', 8, 'SOURCE_METADATA'),
         ('Comprobante de Ingreso (Municipales en Gral)', 'Comprobante de Ingreso (Municipales en Gral)', 9, 'SOURCE_METADATA'),
         ('Factura Exportación', 'Factura Exportación', 10, 'SOURCE_METADATA'),
         ('Remito', 'Remito', 11, 'SOURCE_METADATA'),
         ('NC', 'NC', 12, 'SOURCE_METADATA'),
         ('ND', 'ND', 13, 'SOURCE_METADATA'),
         ('FC', 'FC', 14, 'SOURCE_METADATA'),
         ('RTO', 'RTO', 15, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Tipo_de_registro__c  (11 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Tipo_de_registro__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('PO', 'PO', 2, 'SOURCE_METADATA'),
         ('Direct Voucher', 'Direct Voucher', 3, 'SOURCE_METADATA'),
         ('Financial Order', 'Financial Order', 4, 'SOURCE_METADATA'),
         ('OC', 'OC', 5, 'SOURCE_METADATA'),
         ('OF', 'OF', 6, 'SOURCE_METADATA'),
         ('FTS', 'FTS', 7, 'SOURCE_METADATA'),
         ('Insumos C', 'Insumos C', 8, 'SOURCE_METADATA'),
         ('Entrega', 'Entrega', 9, 'SOURCE_METADATA'),
         ('Insumos ANT', 'Insumos ANT', 10, 'SOURCE_METADATA'),
         ('Insumos OC', 'Insumos OC', 11, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- ROSPBU | ROSPBU-Invoice | ROSPBU_Withholding__c  (12 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'ROSPBU-Invoice' AND p.sf_source_field_api_name = 'ROSPBU_Withholding__c',
     (VALUES
         ('No aplica', 'No aplica', 1, 'SOURCE_METADATA'),
         ('A37', 'A37', 2, 'SOURCE_METADATA'),
         ('A20', 'A20', 3, 'SOURCE_METADATA'),
         ('5', '5', 4, 'SOURCE_METADATA'),
         ('27', '27', 5, 'SOURCE_METADATA'),
         ('21', '21', 6, 'SOURCE_METADATA'),
         ('A22', 'A22', 7, 'SOURCE_METADATA'),
         ('24', '24', 8, 'SOURCE_METADATA'),
         ('19', '19', 9, 'SOURCE_METADATA'),
         ('25', '25', 10, 'SOURCE_METADATA'),
         ('0', '0', 11, 'SOURCE_METADATA'),
         ('IGV', 'IGV', 12, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('ROSPBU')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Configuration-Data | Operator__c  (5 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Configuration-Data' AND p.sf_source_field_api_name = 'Operator__c',
     (VALUES
         ('Equal to', 'Equal to', 1, 'SOURCE_METADATA'),
         ('Less than', 'Less than', 2, 'SOURCE_METADATA'),
         ('Greater than', 'Greater than', 3, 'SOURCE_METADATA'),
         ('Less than or equal to', 'Less than or equal to', 4, 'SOURCE_METADATA'),
         ('Greater than or equal to', 'Greater than or equal to', 5, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Configuration-Data | SJO_Estado__c  (5 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Configuration-Data' AND p.sf_source_field_api_name = 'SJO_Estado__c',
     (VALUES
         ('Pending VIP', 'Pending VIP', 1, 'SOURCE_METADATA'),
         ('Indexing BU', 'Indexing BU', 2, 'SOURCE_METADATA'),
         ('Indexing', 'Indexing', 3, 'SOURCE_METADATA'),
         ('Rejected', 'Rejected', 4, 'SOURCE_METADATA'),
         ('Pending Coding', 'Pending Coding', 5, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Configuration-Data | SJO_From_Address_Type__c  (2 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Configuration-Data' AND p.sf_source_field_api_name = 'SJO_From_Address_Type__c',
     (VALUES
         ('Single Invoice Creation', 'Single Invoice Creation', 1, 'SOURCE_METADATA'),
         ('Multiple Invoice Creation', 'Multiple Invoice Creation', 2, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Configuration-Data | SJO_Subproceso__c  (7 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Configuration-Data' AND p.sf_source_field_api_name = 'SJO_Subproceso__c',
     (VALUES
         ('Raw Material', 'Raw Material', 1, 'SOURCE_METADATA'),
         ('Indirect Spend', 'Indirect Spend', 2, 'SOURCE_METADATA'),
         ('TRPC', 'TRPC', 3, 'SOURCE_METADATA'),
         ('Freight', 'Freight', 4, 'SOURCE_METADATA'),
         ('Utilities', 'Utilities', 5, 'SOURCE_METADATA'),
         ('Admin', 'Admin', 6, 'SOURCE_METADATA'),
         ('Other', 'Other', 7, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Configuration-Data | Type__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Configuration-Data' AND p.sf_source_field_api_name = 'Type__c',
     (VALUES
         ('Approver Data', 'Approver Data', 1, 'SOURCE_METADATA'),
         ('From Address', 'From Address', 2, 'SOURCE_METADATA'),
         ('Filter Mapping', 'Filter Mapping', 3, 'SOURCE_METADATA'),
         ('Batch Mapping', 'Batch Mapping', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Categoria_Excepcion__c  (39 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Categoria_Excepcion__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('E1-Missing', 'E1-Missing', 2, 'SOURCE_METADATA'),
         ('Issues with- GR or Desc & Pack Slip', 'Issues with- GR or Desc & Pack Slip', 3, 'SOURCE_METADATA'),
         ('E2-Missing', 'E2-Missing', 4, 'SOURCE_METADATA'),
         ('Issues with- PO or Contract or WBS #', 'Issues with- PO or Contract or WBS #', 5, 'SOURCE_METADATA'),
         ('E3-Quantity Mismatch', 'E3-Quantity Mismatch', 6, 'SOURCE_METADATA'),
         ('E4-Price Mismatch', 'E4-Price Mismatch', 7, 'SOURCE_METADATA'),
         ('E5-Missing Service Entry', 'E5-Missing Service Entry', 8, 'SOURCE_METADATA'),
         ('E6-Invoice Awaiting Approval', 'E6-Invoice Awaiting Approval', 9, 'SOURCE_METADATA'),
         ('E7-Invoice needs Cost Code', 'E7-Invoice needs Cost Code', 10, 'SOURCE_METADATA'),
         ('E8-Invoice needs GL', 'E8-Invoice needs GL', 11, 'SOURCE_METADATA'),
         ('E9-Invalid', 'E9-Invalid', 12, 'SOURCE_METADATA'),
         ('Blocked:- Cost Centre or GL', 'Blocked:- Cost Centre or GL', 13, 'SOURCE_METADATA'),
         ('E10-Missing Credit Note', 'E10-Missing Credit Note', 14, 'SOURCE_METADATA'),
         ('Invoice', 'Invoice', 15, 'SOURCE_METADATA'),
         ('E11-Awaiting Block Release', 'E11-Awaiting Block Release', 16, 'SOURCE_METADATA'),
         ('E12-Missing Contact Name', 'E12-Missing Contact Name', 17, 'SOURCE_METADATA'),
         ('Location', 'Location', 18, 'SOURCE_METADATA'),
         ('E13-PO# not quoted on invoice', 'E13-PO# not quoted on invoice', 19, 'SOURCE_METADATA'),
         ('E14-Missing VAT # or Tax Code Issue', 'E14-Missing VAT # or Tax Code Issue', 20, 'SOURCE_METADATA'),
         ('E15-Error in Withholding Tax', 'E15-Error in Withholding Tax', 21, 'SOURCE_METADATA'),
         ('E16-Missing Bank Detail', 'E16-Missing Bank Detail', 22, 'SOURCE_METADATA'),
         ('E17-Missing Vendor Pay Term', 'E17-Missing Vendor Pay Term', 23, 'SOURCE_METADATA'),
         ('E18-Intercompany Pending -Invoice', 'E18-Intercompany Pending -Invoice', 24, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 25, 'SOURCE_METADATA'),
         ('E19-Currency Clarification', 'E19-Currency Clarification', 26, 'SOURCE_METADATA'),
         ('Currency Mismatch', 'Currency Mismatch', 27, 'SOURCE_METADATA'),
         ('E20-Vendor Creation', 'E20-Vendor Creation', 28, 'SOURCE_METADATA'),
         ('E21-Vendor Modification', 'E21-Vendor Modification', 29, 'SOURCE_METADATA'),
         ('Amendment', 'Amendment', 30, 'SOURCE_METADATA'),
         ('E22-System Interface Issues', 'E22-System Interface Issues', 31, 'SOURCE_METADATA'),
         ('E23-Invoice Received in Advance State', 'E23-Invoice Received in Advance State', 32, 'SOURCE_METADATA'),
         ('E24-Month end Invoice Posting hold', 'E24-Month end Invoice Posting hold', 33, 'SOURCE_METADATA'),
         ('E25-Missing Accrual info from BU', 'E25-Missing Accrual info from BU', 34, 'SOURCE_METADATA'),
         ('E26-Additional Carriage', 'E26-Additional Carriage', 35, 'SOURCE_METADATA'),
         ('Freight Charge', 'Freight Charge', 36, 'SOURCE_METADATA'),
         ('E27-Multiple Queries', 'E27-Multiple Queries', 37, 'SOURCE_METADATA'),
         ('E28-Invoice Address differs from PO Address', 'E28-Invoice Address differs from PO Address', 38, 'SOURCE_METADATA'),
         ('Speed Release', 'Speed Release', 39, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Categoria_Rechazo__c  (19 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Categoria_Rechazo__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('R1-Wrong Bill to Address', 'R1-Wrong Bill to Address', 2, 'SOURCE_METADATA'),
         ('R2-Incomplete Invoice', 'R2-Incomplete Invoice', 3, 'SOURCE_METADATA'),
         ('R3-Missing Invoice Number', 'R3-Missing Invoice Number', 4, 'SOURCE_METADATA'),
         ('R4-Missing Invoice Date', 'R4-Missing Invoice Date', 5, 'SOURCE_METADATA'),
         ('R5-Missing Invoice Total', 'R5-Missing Invoice Total', 6, 'SOURCE_METADATA'),
         ('R6-Missing Invoice Tax # or VAT Code', 'R6-Missing Invoice Tax # or VAT Code', 7, 'SOURCE_METADATA'),
         ('R7-Merged Invoice', 'R7-Merged Invoice', 8, 'SOURCE_METADATA'),
         ('Credit Note', 'Credit Note', 9, 'SOURCE_METADATA'),
         ('R8-Poor Quality Scanning', 'R8-Poor Quality Scanning', 10, 'SOURCE_METADATA'),
         ('R9-Non AP Document', 'R9-Non AP Document', 11, 'SOURCE_METADATA'),
         ('R10-Non AP Document- Vendor Reminder', 'R10-Non AP Document- Vendor Reminder', 12, 'SOURCE_METADATA'),
         ('Dunning', 'Dunning', 13, 'SOURCE_METADATA'),
         ('R11-Non AP Document- Vendor Statement', 'R11-Non AP Document- Vendor Statement', 14, 'SOURCE_METADATA'),
         ('R12-Hand Written Invoice Document', 'R12-Hand Written Invoice Document', 15, 'SOURCE_METADATA'),
         ('R13-Invoice Received in Editable format', 'R13-Invoice Received in Editable format', 16, 'SOURCE_METADATA'),
         ('R14-Missing Vendor Detail on Invoice', 'R14-Missing Vendor Detail on Invoice', 17, 'SOURCE_METADATA'),
         ('Credit', 'Credit', 18, 'SOURCE_METADATA'),
         ('R15-Duplicate Invoice', 'R15-Duplicate Invoice', 19, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Estado__c  (13 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Estado__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Indexing', 'Indexing', 2, 'SOURCE_METADATA'),
         ('Completed', 'Completed', 3, 'SOURCE_METADATA'),
         ('Pending VIP', 'Pending VIP', 4, 'SOURCE_METADATA'),
         ('Rejected', 'Rejected', 5, 'SOURCE_METADATA'),
         ('Pending OF Creation', 'Pending OF Creation', 6, 'SOURCE_METADATA'),
         ('Pending Exception', 'Pending Exception', 7, 'SOURCE_METADATA'),
         ('Pending Approval', 'Pending Approval', 8, 'SOURCE_METADATA'),
         ('Pending OF Approval', 'Pending OF Approval', 9, 'SOURCE_METADATA'),
         ('Pending Coding', 'Pending Coding', 10, 'SOURCE_METADATA'),
         ('Exception', 'Exception', 11, 'SOURCE_METADATA'),
         ('Pending Additional Approval', 'Pending Additional Approval', 12, 'SOURCE_METADATA'),
         ('Indexing BU', 'Indexing BU', 13, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Expiry_Days__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Expiry_Days__c',
     (VALUES
         ('30 Days', '30 Days', 1, 'SOURCE_METADATA'),
         ('21 Days', '21 Days', 2, 'SOURCE_METADATA'),
         ('15 Days', '15 Days', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Instruction__c  (30 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Instruction__c',
     (VALUES
         ('Adelanto de Dinero', 'Adelanto de Dinero', 1, 'SOURCE_METADATA'),
         ('Anticipo', 'Anticipo', 2, 'SOURCE_METADATA'),
         ('Anulación de PK', 'Anulación de PK', 3, 'SOURCE_METADATA'),
         ('Transeferencia', 'Transeferencia', 4, 'SOURCE_METADATA'),
         ('Cheque', 'Cheque', 5, 'SOURCE_METADATA'),
         ('Aplicación (pedimentos, NA, otros)', 'Aplicación (pedimentos, NA, otros)', 6, 'SOURCE_METADATA'),
         ('Aplicación contable', 'Aplicación contable', 7, 'SOURCE_METADATA'),
         ('en cero', 'en cero', 8, 'SOURCE_METADATA'),
         ('Cambio de fecha de pago', 'Cambio de fecha de pago', 9, 'SOURCE_METADATA'),
         ('Cambio de instrumento de pago', 'Cambio de instrumento de pago', 10, 'SOURCE_METADATA'),
         ('Cambio de JDE', 'Cambio de JDE', 11, 'SOURCE_METADATA'),
         ('Cambio de pagador alterno', 'Cambio de pagador alterno', 12, 'SOURCE_METADATA'),
         ('Cambios en JDE', 'Cambios en JDE', 13, 'SOURCE_METADATA'),
         ('Cancelacion', 'Cancelacion', 14, 'SOURCE_METADATA'),
         ('Eliminar Documentos', 'Eliminar Documentos', 15, 'SOURCE_METADATA'),
         ('Compensacion de Saldos', 'Compensacion de Saldos', 16, 'SOURCE_METADATA'),
         ('Comprobación Adelanto de Dinero', 'Comprobación Adelanto de Dinero', 17, 'SOURCE_METADATA'),
         ('Errores Antiguos-Recientes- CORRECCIONES', 'Errores Antiguos-Recientes- CORRECCIONES', 18, 'SOURCE_METADATA'),
         ('Fondos Fijos', 'Fondos Fijos', 19, 'SOURCE_METADATA'),
         ('Notas de Ajuste', 'Notas de Ajuste', 20, 'SOURCE_METADATA'),
         ('Pago Provisional', 'Pago Provisional', 21, 'SOURCE_METADATA'),
         ('Pagos (Normal, Manual, Fianzas, Prestamos, Renta, Cosecha)', 'Pagos (Normal, Manual, Fianzas, Prestamos, Renta, Cosecha)', 22, 'SOURCE_METADATA'),
         ('Pago sin Orden de Compra', 'Pago sin Orden de Compra', 23, 'SOURCE_METADATA'),
         ('Pagos Manuales', 'Pagos Manuales', 24, 'SOURCE_METADATA'),
         ('Pagos Programados', 'Pagos Programados', 25, 'SOURCE_METADATA'),
         ('Reembolso', 'Reembolso', 26, 'SOURCE_METADATA'),
         ('Registro Notas de Credito', 'Registro Notas de Credito', 27, 'SOURCE_METADATA'),
         ('Solicitud', 'Solicitud', 28, 'SOURCE_METADATA'),
         ('Modificacion de fondeo', 'Modificacion de fondeo', 29, 'SOURCE_METADATA'),
         ('Urgent Payment', 'Urgent Payment', 30, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Invoice_Sub_Type__c  (3 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Invoice_Sub_Type__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Direct Voucher', 'Direct Voucher', 2, 'SOURCE_METADATA'),
         ('Financial Order', 'Financial Order', 3, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Source__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Source__c',
     (VALUES
         ('Manual', 'Manual', 1, 'SOURCE_METADATA'),
         ('Email', 'Email', 2, 'SOURCE_METADATA'),
         ('On Base', 'On Base', 3, 'SOURCE_METADATA'),
         ('API invoice', 'API invoice', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Subproceso__c  (8 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Subproceso__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Raw Material', 'Raw Material', 2, 'SOURCE_METADATA'),
         ('Indirect Spend', 'Indirect Spend', 3, 'SOURCE_METADATA'),
         ('TRPC', 'TRPC', 4, 'SOURCE_METADATA'),
         ('Freight', 'Freight', 5, 'SOURCE_METADATA'),
         ('Utilities', 'Utilities', 6, 'SOURCE_METADATA'),
         ('Admin', 'Admin', 7, 'SOURCE_METADATA'),
         ('Other', 'Other', 8, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Team__c  (7 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Team__c',
     (VALUES
         ('SJO Indexing Team', 'SJO Indexing Team', 1, 'SOURCE_METADATA'),
         ('SJO Approver Team', 'SJO Approver Team', 2, 'SOURCE_METADATA'),
         ('SJO Exception Team', 'SJO Exception Team', 3, 'SOURCE_METADATA'),
         ('SJO Requisition Team', 'SJO Requisition Team', 4, 'SOURCE_METADATA'),
         ('SJO Super User', 'SJO Super User', 5, 'SOURCE_METADATA'),
         ('SJO VIP Team', 'SJO VIP Team', 6, 'SOURCE_METADATA'),
         ('SJO Indexing BU Team', 'SJO Indexing BU Team', 7, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Tipo_de_documento__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Tipo_de_documento__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('Factura', 'Factura', 2, 'SOURCE_METADATA'),
         ('NC', 'NC', 3, 'SOURCE_METADATA'),
         ('ND', 'ND', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

-- SJO | SJO-Invoice | SJO_Tipo_de_registro__c  (4 values)
INSERT INTO latam.app_picklist_value_master (application_id, picklist_id, value_code, value_label, display_order, source_basis)
SELECT p.application_id, p.id, v.code, v.lbl, v.ord, v.basis
FROM latam.app_applications a
JOIN latam.app_picklist_master p ON p.application_id = a.id AND p.sf_source_object_name = 'SJO-Invoice' AND p.sf_source_field_api_name = 'SJO_Tipo_de_registro__c',
     (VALUES
         ('None', 'None', 1, 'SOURCE_METADATA'),
         ('PO', 'PO', 2, 'SOURCE_METADATA'),
         ('Direct Voucher', 'Direct Voucher', 3, 'SOURCE_METADATA'),
         ('Financial Order', 'Financial Order', 4, 'SOURCE_METADATA')
     ) AS v (code, lbl, ord, basis)
WHERE lower(a.code) = lower('SJO')
ON CONFLICT ON CONSTRAINT uq_picklist_value_master_order DO NOTHING;

