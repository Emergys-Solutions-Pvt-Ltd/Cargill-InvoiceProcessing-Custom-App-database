# SJO: old `sjo.sjo_invoices` -> `"LATAM_V2".sjo_invoice`

Excel source: the DB team's SJO workbook, sheet **SJO-Invoice** (column A = Salesforce column, D = Field Label).
The compatibility view `"LATAM_V2".vw_sjo_invoice_summary` exposes the old `sjo.vw_invoice_summary` columns
built from these sources. Write paths: `usp_sjo_invoice_create_batch` (C), `usp_sjo_invoice_update_details` (D),
`usp_sjo_invoice_update_status` (S), `usp_sjo_invoice_send_to_previous_team` (T), `usp_sjo_invoice_sjo_fields_save` (F).

Related tables: vendor = `sjo_cuit` (Excel sheet SJO-CUIT; `"Name"` = **CUIT ID**, `"SJO_Vendor_Name__c"` = **Vendor Name**,
`"SJO_AB_Number__c"` = **AB Number**, `"SJO_AB_Name__c"` = **AB Name**), linked by `sjo_invoice."SJO_ID_Fiscal__c"` -> `sjo_cuit."Id"`.
Country / BU / ERP masters: `country_master`, `business_unit_master`, `erp_master` (their uuid ids are what the API's
`country_id` / `business_unit_id` / `erp_system_id` now mean; sjo_invoice stores the **code** text).
Team: `team_master` row of the SJO app whose `team_name` (else `team_code`) equals `"SJO_Team__c"`.

## Old columns

| old `sjo.sjo_invoices` column | LATAM_V2 `sjo_invoice` column | Excel Field Label (SJO.txt) | note |
|---|---|---|---|
| `id` uuid | `"Id"` varchar(18) | (Id) | API id is now varchar(18). App-created rows: `ufn_new_record_id()` ('APP' + 15 chars). |
| `invoice_code` | `"Name"` | SJO Invoice Name | Salesforce auto number; app rows store the code given by the user (C). Lookups by code use `"Name"`. |
| `module_id` | — | — | Constant: SJO `application_master.app_id` (view `module_id`). |
| `vendor_id` | `"SJO_ID_Fiscal__c"` -> `sjo_cuit` | ID Fiscal | vendor_name = `sjo_cuit."SJO_Vendor_Name__c"`, cuit = `sjo_cuit."Name"`. C creates the sjo_cuit row when the ID Fiscal is new. |
| `station_id` | `"SJO_Pais__c"` (read only) | Pais | SJO has no country station; view `country_station` = country text. The `country_station` input of C is ignored. |
| `invoice_1a` | `"SJO_N_de_Factura__c"` | N° de Factura | C stores invoice_1a here; view truncates to varchar(30) (shared type). |
| `invoice_2a` | — | — | No counterpart; NULL, ignored on create. |
| `first_invoice_number` | `"SJO_N_de_Factura__c"` | N° de Factura | Same source as invoice_1a. |
| `second_invoice_number` | — | — | NULL. |
| `invoice_date` | `"SJO_Fecha_de_la_factura__c"` | Fecha de la factura | varchar in LATAM_V2; parsed by `ufn_sjo_as_date` (YYYY-MM-DD or DD/MM/YYYY). |
| `expiry_days` | `"SJO_Expiry_Days__c"` | Expiry Days | Picklist '30 Days' / '21 Days' / '15 Days' -> leading number. |
| `invoice_expiry_date` | `"SJO_CUIT_Fecha_de_vencimiento_de_la_fact__c"`, else `"SJO_Fecha_de_vencimiento_de_la_factura_F__c"` | Fecha de vencimiento de la factura / SJO Fecha de vencimiento de la factura F | Parsed text dates. |
| `support_team` | — | — | Always false. |
| `pre_settlement_number` | `"SJO_Settlement_Number__c"` | Settlement Number | numeric -> text. |
| `credit_note` | `"SJO_Tipo_de_documento__c"` = 'NC' | Tipo de documento | NC = nota de crédito. |
| `currency_code` | `"SJO_Moneda_de_la_factura__c"` | Moneda de la factura | |
| `amount` | `"SJO_Total_de_la_factura__c"` | Total de la factura | NULL shown as 0. C stores amount here. |
| `invoice_subtotal` | `"SJO_Subtotal__c"` | Subtotal | C stores amount here (as the old function did). |
| `invoice_subtotal_with_tax` | `"SJO_Total_de_la_factura__c"` | Total de la factura | |
| `status` | `"SJO_Estado__c"` | Estado | Picklist `ufn_picklist_values(<SJO app_id>, 'SJO_Estado__c')` (C, S). Default on create 'Indexing' (old 'Pending' is not an SJO value). |
| `reception_date` | `"SJO_Fecha_de_recibido__c"` | Fecha de recibido | Text date (C writes YYYY-MM-DD); falls back to `"CreatedDate"::date`. |
| `email_reception_date` | `"CreatedDate"` when `"SJO_Source__c"` = 'Email' | Source | No email timestamp column; ignored on create. |
| `process_id` | — (process_name = `"SJO_Subproceso__c"`) | Subproceso | No process master: process_id NULL; D rejects a non-NULL id. |
| `origin_city_id` | — | — | NULL; D rejects a non-NULL id. |
| `destination_city_id` | — | — | NULL; D rejects a non-NULL id. |
| `team_id` | `"SJO_Team__c"` -> `team_master` | Team | Text picklist matched by team_name / team_code within the SJO app. T writes the previous team's team_name. |
| `assigned_user_id` | `"SJO_Assign_To__c"` | Assign To | Lookup(User) varchar(255) holding `application_user.user_id::text` (C, D; T clears it). |
| `claim_number` | — | — | No counterpart; NULL. D validates >= 0 and ignores it. |
| `additional_info` | `"SJO_General_Comments__c"` | General Comments | D (max 1000 kept). |
| `filenet_id` | — | — | NULL (SJO uses OnBase, `"SJO_Carpeta_de_OnBase__c"`, not mapped). |
| `id_fiscal` | `"SJO_ID_Fiscal__c"` -> `sjo_cuit."Name"` | ID Fiscal | The column is a FK to sjo_cuit; the fiscal number is the CUIT's Name (C, F create the sjo_cuit row if missing). |
| `ab_number` | `"SJO_A_B_Number__c"` (read falls back to `"SJO_CUIT_AB_Number__c"`, `sjo_cuit."SJO_AB_Number__c"`) | A.B. Number | C, F. |
| `ab_name` | `"SJO_A_B_Name__c"` (read falls back to `"SJO_CUIT_AB_Name__c"`, `sjo_cuit."SJO_AB_Name__c"`) | A.B. Name | Salesforce formula (= CUIT AB Name), stored by C, F. |
| `flow_turn_down` | `"SJO_Flow_Turn_check__c"` | Flow Turn check | C, F. |
| `critical_vendor` | `"SJO_Urgente__c"` | Urgente | Closest match (vendor-level urgency); confirm with the DB team. C, F. |
| `urgent_invoice` | `"SJO_Urgent_Invoice__c"` | Urgent Invoice | C, F. |
| `country_id` | `"SJO_Pais__c"` (text) | Pais | Resolved to `country_master.country_id` by code, then name. C, F store `country_code`. |
| `business_unit_id` | `"SJO_BU__c"` (text) | BU | Resolved to `business_unit_master.business_unit_id`. C, F store `business_unit_code`. |
| `erp_system_id` | `"SJO_ERP__c"` (text) | ERP | Resolved to `erp_master.erp_id`. C, F store `erp_code`. |
| `created_by` | `app_created_by` | — | `actor::text`; name via `ufn_user_name`. Salesforce rows: NULL (not a uuid). |
| `created_at` | `"CreatedDate"` / `app_created_at` | — | Both set by C. |
| `updated_by` | — | — | No `app_updated_by`; `"LastModifiedById"` is varchar(18). NULL. |
| `updated_at` | `"LastModifiedDate"` | — | Set to now() by every write; sjo_fields.updated_at. |
| (soft delete) | `app_deleted_at` / `"IsDeleted"` | — | Rows with either set are invisible. |
| (`invoice_external_refs`, is_manual) | `"Id" LIKE 'APP%'` | — | is_manual = created by the app. |
| (`invoice_source_emails`) | `"SJO_Email_Subject__c"`, `"SJO_Email_Description__c"`, `"SJO_Html_Email_Description__c"`, `"SJO_Client_Email__c"` | Email Subject, Email Description, Html Email Description, Client Email | Rebuilt source_email in get_by_code (from_address = Client Email; no to / cc / message id). |
| (`invoice_attachments`, `invoice_line_items`) | — | — | Not ported: '[]'. `sjo_code_table` (coding lines) is not exposed as line items. |
| (C sets) | `"SJO_Source__c"` = 'Manual' | Source | |

## LATAM_V2 `sjo_invoice` columns with no old counterpart

| column | type | Excel Field Label |
|---|---|---|
| `OwnerId` | character varying(18) | Owner |
| `SystemModstamp` | timestamp with time zone |  |
| `LastActivityDate` | date |  |
| `LastViewedDate` | timestamp with time zone |  |
| `LastReferencedDate` | timestamp with time zone |  |
| `Pending_Exception_Comment__c` | text | Pending Exception Comment |
| `SJO_Approver_Comments__c` | text | Approver Comments |
| `SJO_Approver__c` | character varying(255) | Approver |
| `SJO_Invoice_Number_Numeric__c` | numeric | Invoice Number Numeric |
| `SJO_Categoria_Excepcion__c` | character varying(255) | Categoria Excepcion |
| `SJO_Categoria_Rechazo__c` | character varying(255) | Categoria Rechazo |
| `SJO_OF_Approver10__c` | character varying(255) | OF Approver10 |
| `SJO_Coding_Completed__c` | boolean | Coding Completed |
| `SJO_OF_Approver1__c` | character varying(255) | OF Approver1 |
| `SJO_Exception_Comment__c` | text | Exception Comment |
| `SJO_Last_ModifiedBy_Name__c` | character varying(255) | Last ModifiedBy Name |
| `SJO_OF_Approver2__c` | character varying(255) | OF Approver2 |
| `SJO_ID_solicitud_de_servicio__c` | character varying(255) | ID solicitud de servicio |
| `SJO_Inst_De_Pago__c` | character varying(255) | Inst De Pago |
| `SJO_Inst_Pago__c` | character varying(255) | Inst Pago |
| `SJO_OF_Approver3__c` | character varying(255) | OF Approver3 |
| `SJO_Invoice_Id__c` | character varying(255) | Invoice Id |
| `SJO_Invoice_Number_Formula__c` | character varying(255) | Invoice Number |
| `SJO_Invoice_Sub_Type__c` | character varying(255) | Invoice Sub Type |
| `SJO_OF_Approver4__c` | character varying(255) | OF Approver4 |
| `SJO_OF_Approver5__c` | character varying(255) | OF Approver5 |
| `SJO_IsInvoiceCompleted__c` | boolean | IsInvoiceCompleted |
| `SJO_Is_Approver_User__c` | boolean | Is Approver User |
| `SJO_N_de_OF__c` | numeric | N de OF |
| `SJO_N_de_documento__c` | character varying(255) | N° de documento |
| `SJO_PO_Completed__c` | boolean | PO Completed |
| `SJO_PO_Number__c` | character varying(255) | PO Number |
| `SJO_Plazo_de_Pago_CUIT__c` | numeric | Plazo de Pago |
| `SJO_Plazo_de_Pago__c` | numeric | Plazo de Pago |
| `SJO_Reject_Reason__c` | character varying(255) | Reject Reason |
| `SJO_OF_Approver6__c` | character varying(255) | OF Approver6 |
| `SJO_Specific_User__c` | character varying(255) | Coding User |
| `SJO_OF_Approver7__c` | character varying(255) | OF Approver7 |
| `SJO_OF_Approver8__c` | character varying(255) | OF Approver8 |
| `SJO_Team_Analyst__c` | character varying(255) | Team Analyst |
| `SJO_Tipo_de_registro__c` | character varying(255) | Tipo de registro |
| `SJO_OF_Approver9__c` | character varying(255) | OF Approver9 |
| `SJO_Use_Delegated_Approver__c` | boolean | Use Delegated Approver |
| `SJO_User__c` | character varying(255) | User |
| `SJO_Usuario_BUlkp__c` | character varying(255) | Usuario BU |
| `SJO_isException__c` | boolean | isException |
| `SJO_isRejected__c` | boolean | isRejected |
| `SJO_Vendor_Email1__c` | character varying(255) | Vendor Email1 |
| `SJO_is_Invoice_Saved__c` | boolean | is Invoice Saved |
| `SJO_is_pending_Exception__c` | boolean | is pending Exception |
| `is_Usario_Bu_User__c` | boolean | is Usario Bu User |
| `is_coding_user__c` | boolean | is coding user |
| `SJO_Vendor_Email2__c` | character varying(255) | Vendor Email2 |
| `SJO_Vendor_Email3__c` | character varying(255) | Vendor Email3 |
| `SJO_Vendor_Email4__c` | character varying(255) | Vendor Email4 |
| `SJO_Download_Attachments__c` | character varying(255) | Download Attachments |
| `SJO_Skip_Approval_Step__c` | boolean | Skip Approval Step |
| `SJO_Carpeta_de_OnBase__c` | character varying(255) | Carpeta de OnBase |
| `SJO_Empresa_Receptora__c` | character varying(255) | Empresa Receptora |
| `SJO_Folio__c` | character varying(255) | Folio |
| `SJO_Forma_de_Pago__c` | numeric | Forma de Pago |
| `SJO_Instruction__c` | character varying(255) | Instruction |
| `SJO_JSON_Request_Body__c` | character varying(255) | JSON Request Body |
| `SJO_Metodo_de_Pago__c` | character varying(255) | Método de Pago |
| `SJO_N_de_OF_Formula__c` | character varying(255) | N de OF |
| `SJO_RFC_Receptor__c` | character varying(255) | RFC Receptor |
| `SJO_Responsible_user__c` | character varying(255) | Responsible user |
| `SJO_Status_AP__c` | character varying(255) | Status AP |
| `BMCRF_isParentInvoice__c` | boolean | isParentInvoice |
| `SJO_Batch_Name__c` | character varying(255) | Batch Name |
| `SJO_Batch_Number__c` | character varying(18) | Batch Number |
| `SJO_Filter_Name__c` | character varying(18) | Filter Name |
| `SJO_Parent_Invoice__c` | character varying(18) | Parent Invoice |
