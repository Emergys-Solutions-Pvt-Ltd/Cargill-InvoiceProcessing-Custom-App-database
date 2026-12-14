# ROSPBU: old `rospbu.rospbu_invoices` -> `"LATAM_V2".rospbu_invoice`

Excel labels come from the DB team's file (ROSPBU.txt, sheet ROSPBU-Invoice, column D "Field Label").
"view" = `"LATAM_V2".vw_rospbu_invoice_summary`, "fields" = `ufn_rospbu_invoice_fields` (rospbu_fields JSON),
"create" = `usp_rospbu_invoice_create_batch`, "details" = `usp_rospbu_invoice_update_details`.
When two columns are listed, the first is written by the app and read first; the second is a fallback for
Salesforce rows.

## 1. Every old column

| Old column (rospbu.rospbu_invoices) | LATAM_V2 rospbu_invoice column | Excel Field Label | Note |
|---|---|---|---|
| id (uuid) | `"Id"` varchar(18) | - | App rows get `ufn_new_record_id()` ('APP...'). Result ids are varchar(18) now. |
| invoice_code | `"Name"` | ROSPBU Invoice Name | Auto Number in Salesforce; the app writes the backend's code (INV-ROSPBU-nnnnnn). Not unique in LATAM_V2 (no constraint): functions take the newest visible row. |
| module_id | - | - | No column: the module is application_master ROSPBU (`app_id`); view column module_id = that app_id. |
| vendor_id | `"ROSPBU_ID_Fiscal__c"` -> rospbu_cuit."Id" | ID Fiscal | Vendor = rospbu_cuit: vendor_name = `"ROSPBU_Vendor_Name__c"` (Vendor Name), cuit = `"Name"` (CUIT ID). Create finds the CUIT by `"Name"` or inserts a rospbu_cuit row. |
| station_id | `"ROSPBU_Pais__c"` (as country_station) | Pais | No station in ROSPBU; view country_station = País. Input country_station is ignored. |
| invoice_1a | - | - | No column; view NULL; create ignores it. |
| invoice_2a | - | - | No column; view NULL; create ignores it. |
| first_invoice_number | `"ROSPBU_N_de_Factura__c"` | N° de Factura | Read only. |
| second_invoice_number | - | - | NULL. |
| invoice_date | `"ROSPBU_Fecha_de_la_factura__c"`, `"Fecha_de_Fc__c"` | Fecha de la factura / Fecha de Fc | varchar in LATAM_V2 (Salesforce Date); parsed by `ufn_rospbu_text_date`. Create writes "Fecha de Fc" (form field). DUPLICATE. |
| expiry_days | `"ROSPBU_Expiry_Days__c"` | Expiry Days | Picklist '30 Days' / '21 Days' / '15 Days' -> leading number. |
| invoice_expiry_date | `"ROSPB_Fecha_de_vencimiento_de_la_factura__c"`, `"ROS_Fecha_de_vencimiento_de_la_factura_F__c"`, `"Fecha_de_Vencimiento__c"` | Fecha de vencimiento de la factura / ... F (formula) / Fecha de Vencimiento | First parsable date wins. DUPLICATE (3 columns). |
| support_team | - | - | No column; view false. |
| pre_settlement_number | `"ROSPBU_Settlement_Number__c"` (numeric -> text) | Settlement Number | Read only. |
| credit_note | `"ROSPBU_Tipo_de_documento__c"` ILIKE 'Nota de Cr%' | Tipo de documento | Derived. |
| currency_code | `"ROSPBU_Moneda_de_la_factura__c"`, `"Moneda_de_la_Fc__c"` | Moneda de la factura / Moneda de la Fc | Create writes Moneda de la Fc (form field, default ARS). DUPLICATE. |
| amount | `"ROSPBU_Total_de_la_factura__c"`, `"BMCRF_Inv_Total_de_la_FC__c"`, `"Total_de_la_FC__c"` | Total de la factura / Total de la FC / (no label) | Create writes BMCRF_Inv_Total_de_la_FC__c ("Total de la FC" of the form). DUPLICATE (3 columns). |
| invoice_subtotal | `"ROSPBU_Subtotal__c"` | Subtotal | Read only (old create copied amount; not done now). |
| invoice_subtotal_with_tax | `"ROSPBU_Total_de_la_factura__c"` | Total de la factura | Read only. |
| status | `"ROSPBU_Estado__c"` | Estado | Validated against `ufn_picklist_values(ROSPBU app_id, 'ROSPBU_Estado__c')`. |
| reception_date | `"ROSPBU_Fecha_de_recibido__c"` (fallback `"CreatedDate"`) | Fecha de recibido | Create writes 'YYYY-MM-DD'. |
| email_reception_date | - (view: `"CreatedDate"` when `"ROSPBU_Source__c"` = 'Email') | Source | No column; create ignores the input. |
| claim_number | - | - | No column; view 0; details validates (>= 0) but cannot store it. |
| additional_info | `"BMCRF_Inv_Adicional_Info__c"` | Adicional Info | varchar(255) (old 1000): details/create raise CA400 over 255. |
| filenet_id | - | - | NULL. |
| created_at | `"CreatedDate"`, `app_created_at` | - | Both set by create. |
| updated_at | `"LastModifiedDate"` | - | Set by every update. |
| assigned_user_id | `"ROSPBU_Assign_To__c"` | Assign To | Lookup(User) as varchar(255): stores application_user.user_id::text; view uses ufn_as_uuid / ufn_user_name. |
| created_by | `app_created_by` | - | Actor uuid as text. |
| updated_by | - | - | `"LastModifiedById"` is varchar(18); no app_updated_by -> NULL. |
| team_id | `"ROSPBU_Team__c"` (text) -> team_master | Team | Picklist text; matched to team_master (ROSPBU app) by team_name, then team_code. Send-to-previous writes the team_name. |
| process_id | - | - | No processes table; NULL. |
| origin_city_id | - | - | No cities table; NULL. |
| destination_city_id | - | - | No cities table; NULL. |
| country_id (uuid) | `"ROSPBU_Pais__c"` (text) | Pais | Stores country_master.country_code; read back as country_master by code, then name -> {id = country_id, code, name}. |
| business_unit_id (uuid) | `"ROSPBU_BU__c"` (text) | BU | Stores business_unit_master.business_unit_code; read as above -> business_unit_id. |
| erp_system_id (uuid) | `"ROSPBU_ERP__c"` (text) | ERP | Stores erp_master.erp_code; read as above -> erp_id. |
| retencion | `"ROSPBU_Withholding__c"` | Retencion | Default 'No aplica'. |
| codigo_imputacion | `"BMCRF_Inv_Codigo_imputaci_n__c"` | Codigo imputación | |
| nro_ar | `"BMCRF_Inv_Nro_AR__c"`, `"Nro_AR__c"` | Nro AR / (no label) | DUPLICATE. |
| cantidad | `"BMCRF_Inv_Cantidad__c"`, `"Cantidad__c"` | Cantidad / (no label) | Text in LATAM_V2 (old numeric). DUPLICATE. |
| producto | `"BMCRF_Inv_Producto__c"`, `"Producto__c"` | Producto / (no label) | DUPLICATE. |
| np | `"BMCRF_Inv_NP__c"` | NP | varchar(255) in the DB although Excel says Long Text Area(32090); old 4000 -> CA400 over 255. |
| nro_remito | `"BMCRF_Inv_N_de_remito__c"` | N° de remito | |
| filial | `"BMCRF_Inv_FILIAL__c"` | FILIAL | |
| numero_documento | `"BMCRF_Inv_N_mero_de_Documento__c"`, `"ROSPBU_N_de_documento__c"` | Número de Documento / N° de documento | DUPLICATE. |
| general_comment | `"ROSPBU_General_Comments__c"` | General Comments | text. |
| centro_emisor | `"Centro_Emisor__c"` | Centro Emisor | |
| due_date | `"Fecha_de_Vencimiento__c"`, `"ROSPB_Fecha_de_vencimiento_de_la_factura__c"` | Fecha de Vencimiento / Fecha de vencimiento de la factura | Create writes Fecha_de_Vencimiento__c. DUPLICATE. |
| po_number | `"BMCRF_Inv_n_de_OC__c"`, `"ROSPBU_PO_Number__c"` | (no label) / PO Number | Form label "Nº de OC". DUPLICATE. |
| instrumento_pago | `"Instrumento_de_Pago__c"`, `"ROSPBU_Inst_De_Pago__c"` (`"ROSPBU_Inst_Pago__c"` = formula from CUIT) | Instrumento de Pago / Inst De Pago / Inst Pago | DUPLICATE. |
| timbrado | `"Timbrado__c"` | Timbrado | |
| bp_number | `"BMCRF_Inv_BP_Number__c"` | BP Number | |
| numero_liquidacion | `"BMCRF_Inv_N_mero_de_Liquidaci_n__c"` | Número de Liquidación | |
| branch_plant | `"BMCRF_Inv_Branch_Plant__c"` | Branch Plant | |
| tipo_operacion | - | - | G_TIPO_OPER has no column: create ignores it, fields returns NULL. |

Not on the invoice row any more (separate old tables): attachments, line items, source email
(rebuilt from `"ROSPBU_Client_Email__c"` (Client Email), `"ROSPBU_toEmailAddress__c"` (toEmailAddress),
`"ROSPBU_ccAddress__c"` (ccAddress), `"ROSPBU_Email_Subject__c"` (Email Subject),
`"ROSPBU_Email_Description__c"` (Email Description), received = `"CreatedDate"`), external refs (is_manual is now `"Id" LIKE 'APP%'`).

Other fixed writes on create: `"ROSPBU_Source__c"` = 'Manual', `"IsDeleted"` = false.

## 2. LATAM_V2 rospbu_invoice columns with no old counterpart

| Column | Excel Field Label | Note |
|---|---|---|
| OwnerId | Owner | Salesforce owner. |
| IsDeleted | - | Soft delete (with app_deleted_at). |
| CreatedById, LastModifiedById | Created By / Last Modified By | Salesforce user ids (varchar 18): app leaves NULL. |
| SystemModstamp, LastActivityDate, LastViewedDate, LastReferencedDate | - | Salesforce system. |
| ROSPBU_A_B_Name__c | A.B. Name | Formula from CUIT (AB Name). Duplicate of ROSPBU_CUIT_AB_Name__c? |
| ROSPBU_A_B_Number__c | A.B. Number | Duplicate of ROSPBU_CUIT_AB_Number__c? |
| ROSPBU_CUIT_AB_Name__c | AB Name | |
| ROSPBU_CUIT_AB_Number__c | AB Number | |
| ROSPBU_Approver_Comments__c | Approver Comments | |
| ROSPBU_Approver__c | Approver | Lookup(User). |
| ROSPBU_Categoria_Excepcion__c | Categoria Excepcion | Picklist. |
| ROSPBU_Categoria_Rechazo__c | Categoria Rechazo | Picklist. |
| ROSPBU_Client_Email__c | Client Email | Source email "from". |
| ROSPBU_Coding_Completed__c | Coding Completed | |
| ROSPBU_Download_Attachments__c | Download Attachments | Salesforce formula (hyperlink). |
| ROSPBU_Email_Description__c | Email Description | Source email body. |
| ROSPBU_Email_Subject__c | Email Subject | Source email subject. |
| ROSPBU_Html_Email_Description__c | Html Email Description | |
| ROSPBU_Empresa_Receptora__c | Empresa Receptora | |
| ROSPBU_Exception_Comment__c | Exception Comment | |
| ROSPBU_Flow_Turn_check__c | Flow Turn check | |
| ROSPBU_Folio__c | Folio | |
| ROSPBU_Forma_de_Pago__c | Forma de Pago | |
| ROSPBU_ID_solicitud_de_servicio__c | ID solicitud de servicio | |
| ROSPBU_Inst_Pago__c | Inst Pago | Formula from CUIT. |
| ROSPBU_Invoice_Id__c | Invoice Id | Formula "1". |
| ROSPBU_Invoice_Number_Numeric__c | Invoice Number Numeric | Formula from Name. |
| ROSPBU_Invoice_Number__c | Invoice Number | Formula (hyperlink). |
| ROSPBU_Invoice_Sub_Type__c | Invoice Sub Type | Picklist. |
| ROSPBU_IsInvoiceCompleted__c | IsInvoiceCompleted | |
| ROSPBU_Is_Approver_User__c | Is Approver User | Formula. |
| ROSPBU_JSON_Request_Body__c | JSON Request Body | |
| ROSPBU_Last_ModifiedBy_Name__c | Last ModifiedBy Name | Formula. |
| ROSPBU_Metodo_de_Pago__c | Método de Pago | |
| ROSPBU_N_de_OF__c | N de OF | |
| ROSPBU_OF_Approver1__c .. ROSPBU_OF_Approver10__c | OF Approver1 .. OF Approver10 | Lookup(User). |
| ROSPBU_PO_Completed__c | PO Completed | |
| ROSPBU_Pending_Exception_Comment__c | Pending Exception Comment | |
| ROSPBU_Plazo_de_Pago_CUIT__c | Plazo de Pago | Formula from CUIT; same label as ROSPBU_Plazo_de_Pago__c. |
| ROSPBU_Plazo_de_Pago__c | Plazo de Pago | |
| ROSPBU_RFC_Receptor__c | RFC Receptor | |
| ROSPBU_Reject_Reason__c | Reject Reason | |
| ROSPBU_SJO_ID__c | SJO ID | |
| ROSPBU_SJO_Invoice_No__c | SJO Invoice No | |
| ROSPBU_Skip_Approval_Step__c | Skip Approval Step | |
| ROSPBU_Source__c | Source | Picklist Manual/Email/On Base; create writes 'Manual'. |
| ROSPBU_Specific_User__c | Coding User | Lookup(User). |
| ROSPBU_Subproceso__c | Subproceso | Picklist. |
| ROSPBU_Team_Analyst__c | Team Analyst | Lookup(User). |
| ROSPBU_Tipo_de_registro__c | Tipo de registro | Picklist. |
| ROSPBU_Urgent_Invoice__c | Urgent Invoice | Duplicate of ROSPBU_Urgente__c? |
| ROSPBU_Urgente__c | Urgente | |
| ROSPBU_Use_Delegated_Approver__c | Use Delegated Approver | |
| ROSPBU_User__c | User | Lookup(User). |
| ROSPBU_Usuario_BU__c | Usuario BU | Lookup(User). |
| ROSPBU_Vendor_Email1__c .. 4 | Vendor Email1 .. 4 | |
| ROSPBU_isException__c, ROSPBU_isRejected__c, ROSPBU_is_Invoice_Saved__c, ROSPBU_is_Usario_Bu_User__c, ROSPBU_is_coding_user__c, ROSPBU_is_pending_Exception__c | isException / isRejected / is Invoice Saved / is Usario Bu User / is coding user / is pending Exception | Flags / formulas. |
| isAttachmentCopiedFromSJO__c | isAttachmentCopiedFromSJO | |
| ROSPBU_Contiene_IVA__c | Contiene IVA | Picklist Si/No. |
| ROSPBU_Benef_Alternativo__c, ROSPBU_Benef_Alternativo_name__c | Benef. Alternativo / Benef. Alternativo name | |
| ROSPBU_Anticipo__c, ROSPBU_Number_Anticipo__c | Anticipo / Number Anticipo | |
| ROSPBU_Cod_Autorizacion__c, ROSPBU_Cod_Control__c | Cód Autorización / Cód Control | |
| ROSPBU_ccAddress__c, ROSPBU_toEmailAddress__c | ccAddress / toEmailAddress | Source email cc / to. |
| ROSPBU_Importe_valor_descuento__c, ROSPBU_Importe_valor_exento__c | Importe valor descuento / Importe valor exento | |
| ROSPBU_Pais_de_destino__c | Pais de destino | Picklist. |
| BMCRF_Cuenta_contable__c | Cuenta contable | |
| ROSPBU_Total_sin_descuento__c | Total sin descuento | |
| ROSPBU_compania__c | compania | Picklist. |
| app_deleted_by, app_deleted_at | - | App soft delete. |

## 3. Possible duplicate columns (for the DB team)

| Concept | Columns | Comment |
|---|---|---|
| Invoice total | ROSPBU_Total_de_la_factura__c (numeric, "Total de la factura"), BMCRF_Inv_Total_de_la_FC__c (numeric in DB, Excel says Text(255), "Total de la FC"), Total_de_la_FC__c (numeric, no label) | 3 columns. |
| Nro AR / Cantidad / Producto | BMCRF_Inv_Nro_AR__c / BMCRF_Inv_Cantidad__c / BMCRF_Inv_Producto__c (labelled) vs Nro_AR__c / Cantidad__c / Producto__c (no label in Excel) | Unprefixed ones look like leftovers. |
| PO number | BMCRF_Inv_n_de_OC__c (no label) vs ROSPBU_PO_Number__c ("PO Number") | |
| Document number | BMCRF_Inv_N_mero_de_Documento__c vs ROSPBU_N_de_documento__c | |
| Invoice date | Fecha_de_Fc__c vs ROSPBU_Fecha_de_la_factura__c | Both varchar (Excel: Text / Date). |
| Due date | Fecha_de_Vencimiento__c vs ROSPB_Fecha_de_vencimiento_de_la_factura__c vs ROS_Fecha_de_vencimiento_de_la_factura_F__c (formula) | Note the ROSPB_ / ROS_ prefixes. |
| Currency | Moneda_de_la_Fc__c (USD/PYG/EUR) vs ROSPBU_Moneda_de_la_factura__c | |
| Payment instrument | Instrumento_de_Pago__c vs ROSPBU_Inst_De_Pago__c vs ROSPBU_Inst_Pago__c (formula) | |
| AB name / number | ROSPBU_A_B_Name__c / ROSPBU_A_B_Number__c vs ROSPBU_CUIT_AB_Name__c / ROSPBU_CUIT_AB_Number__c | |
| Urgent | ROSPBU_Urgente__c vs ROSPBU_Urgent_Invoice__c | |
| Plazo de Pago | ROSPBU_Plazo_de_Pago__c vs ROSPBU_Plazo_de_Pago_CUIT__c (formula) | Same label. |
| Retención | ROSPBU_Withholding__c (label "Retencion") | Only one column, but its API name is English. |
