# GP (old schema `gpp`) -> "LATAM_V2"

Old tables `gpp.gpp_invoices` / `gpp.invoice_ccpps` -> LATAM_V2 `gp_invoice` / `gp_ccpp` (Salesforce mirror).
Excel labels from the DB team's GP workbook (sheets GP-Invoice, GP-CCPP). "-" = no counterpart.
Objects: `gp/views/vw_gp_invoice_summary.sql` and `gp/functions/*` (see `gp/_deploy.sql`).

Type notes that apply everywhere:
- Salesforce Date and Date/Time fields are `varchar(255)` in `gp_invoice`. The app reads them with
  `ufn_gp_to_date` / `ufn_gp_to_timestamptz` (NULL when the text is not a date) and writes Date/Time as
  `'YYYY-MM-DDTHH:MI:SS.000+0000'` (UTC, `ufn_gp_sf_datetime`).
- Lookups to Salesforce users hold `application_user.user_id::text` when the app writes them (README rule 5).
- Formula fields (Excel type "Formula") are mirrored values. The app reads them but does not maintain them,
  except where it writes them at create time (marked "written on create").

## gpp.gpp_invoices -> gp_invoice

| Old column | Old type | LATAM_V2 column | LATAM_V2 type | Excel Field Label | Note |
|---|---|---|---|---|---|
| id | uuid | `"Id"` | varchar(18) | - | App rows get `ufn_new_record_id()` ('APP' + 15 chars) |
| invoice_code | varchar(60) | `"Name"` | varchar(255) | GP Invoice Number | Auto Number in SF. The app writes the uploaded code. `"BMCRF_Invoice_Id__c"` (formula = Name) is also written on create |
| module_id | uuid | - | - | - | Always GP: `application_master.app_id` of 'GP' (view column module_id) |
| vendor_id | uuid -> app.vendors | `"BMCRF_CUIT__c"` | varchar(255) | CUIT (Lookup ROS CUIT) | Points to `rospbu_cuit."Id"` (no FK). vendor_name = `rospbu_cuit."ROSPBU_Vendor_Name__c"`, else `"BMCRF_Vendor_Name__c"` |
| station_id | uuid -> app.country_stations | `"BMCRF_Country_Station__c"` | varchar(255) | Country Station | Picklist text (station name only, e.g. 'Rafaela'; old 'ARG - Rafaela' is matched to the picklist value) |
| invoice_1a | varchar(30) | - | - | - | App-only grid column. Not stored (view returns NULL) |
| invoice_2a | varchar(30) | - | - | - | Same as invoice_1a |
| first_invoice_number | varchar(20) | `"BMCRF_1_Invoice_Number__c"` | varchar(255) | 1° Invoice Number | SF Text(5) |
| second_invoice_number | varchar(20) | `"BMCRF_2_Invoice_Number__c"` | varchar(255) | 2° Invoice Number | SF Text(8) |
| invoice_date | date | `"BMCRF_Invoice_Date__c"` | varchar(255) | Invoice Date | Date as text -> `ufn_gp_to_date` |
| expiry_days | integer | - | - | - | NULL. (Closest: `"BMCRF_Payment_Terms__c"`, already mapped from payment_term) |
| invoice_expiry_date | timestamptz | - | - | - | NULL. (Closest: `"BMCRF_Due_Date_Invoice__c"`, already mapped from due_date_invoice) |
| support_team | boolean | - | - | - | Always false |
| pre_settlement_number | varchar(30) | - | - | - | NULL |
| credit_note | boolean | `"BMCRF_Credit_Note__c"` | boolean | Credit Note | NULL -> false |
| currency_code | char(3) | `"BMCRF_Invoice_currency__c"` | varchar(255) | Invoice currency | Picklist ARS/USD/EURO ('EURO' is 4 chars, so the result is varchar). Create writes 'ARS' (old default) |
| amount | numeric(18,2) | `"BMCRF_Invoice_Total__c"` | numeric | Invoice Total | Number(16,2) |
| invoice_subtotal | numeric(18,2) | - | - | - | NULL (the old create copied amount here) |
| invoice_subtotal_with_tax | numeric(18,2) | - | - | - | NULL |
| status | varchar(20) -> app.statuses | `"BMCRF_Status__c"` | varchar(255) | Status | Picklist (34 values in picklist_value_master). Old codes Pending / Processed / Rejected exist. 'Approved' does not (nearest is 'Approved by BU') |
| reception_date | date | `"BMCRF_Reception_Date_Time__c"` | varchar(255) | Reception Date | Date/Time as text. View: its date, else `"CreatedDate"` date (old column was NOT NULL) |
| email_reception_date | timestamptz | `"BMCRF_Email_Reception_Date__c"` | varchar(255) | Email Reception Date | Formula (= CreatedDate) in SF. The app writes it on create |
| claim_number | numeric(18,2) | `"BMCRF_Claim_Number__c"` | numeric | Claim Number | Number(16,2). Create writes 0 |
| additional_info | varchar(1000) | `"BMCRF_Additional_Info__c"` | varchar(255) | Additional Info | SF Long Text Area(32768), but the mirror column is only 255. Max length is now 255 |
| filenet_id | varchar(60) | `"ID_Filenet__c"` | varchar(255) | ID Filenet | |
| invoice_1a_2a_cancel | varchar(50) | `"BMC_1_and_2_Invoice_number_cancel__c"` | varchar(255) | 1° and 2° Invoice number cancel | |
| first_invoice_number_cancel | varchar(5) | `"BMCRF_1_Invoice_Number_Cancel__c"` | varchar(255) | 1° Invoice Number Cancel | |
| second_invoice_number_cancel | varchar(8) | `"BMCRF_2_Invoice_Number_Cancel__c"` | varchar(255) | 2° Invoice Number Cancel | |
| ab_number | varchar(255) | `"BMCRF_AB_Number__c"` | varchar(255) | A.B. Number | (`"BMCRF_GP_AB_Number__c"` "AB Number" is a formula from the CUIT, unmapped) |
| accounting_register | numeric | `"BMCRF_Accounting_Register__c"` | numeric | Accounting Register | |
| code_of_imputation | varchar(255) | `"BMCRF_Code_of_Imputation__c"` | varchar(255) | Code of Imputation | |
| code_of_imputation_str | varchar(255) | `"BMCRF_Code_of_Imputation_Str__c"` | varchar(255) | Code of Imputation | |
| gp_code_of_imputation | text | `"BMCRF_Computation__c"` | varchar(18) | GP Code of Imputation | Lookup -> `gp_code_of_imputation."Id"` (FK) |
| cost_center | numeric | `"BMCRF_Cost_center__c"` | numeric | Cost center | |
| jde_number | varchar(20) | `"BMCRF_JDE_Number__c"` | varchar(255) | JDE Number | |
| nro_de_o6 | varchar(255) | `"BMCRF_Nro_de_O6__c"` | varchar(255) | Nro de O6 | |
| po_number | varchar(255) | `"BMCRF_PO_Number__c"` | varchar(255) | PO Number | |
| x1_number | varchar(255) | `"BMCRF_CE_Number__c"` | varchar(255) | X1 Number | |
| owner_legacy_id | text | `"OwnerId"` | varchar(18) | Owner | Lookup(User,Group) |
| user_legacy_id | text | `"BMCRF_User__c"` | varchar(255) | User | Lookup(User) |
| ros_cuit_legacy_id | text | `"BMCRF_CUIT__c"` | varchar(255) | CUIT | Same column as vendor_id |
| adjustment_approval | varchar(100) | `"BMCRF_Aprobacion_ajuste__c"` | varchar(255) | Aprobacion ajuste | Picklist |
| branch_plant | varchar(100) | `"BMCRF_Branch_Plant__c"` | varchar(255) | Branch Plant | Picklist |
| center | varchar(100) | `"BMCRF_Center__c"` | varchar(255) | Center | Picklist |
| code_type | varchar(100) | `"BMCRF_Code_Type__c"` | varchar(255) | Code Type | Picklist |
| drei | varchar(100) | `"BMCRF_DREI__c"` | varchar(255) | D.R.E.I. | Picklist |
| adjustment_doc | varchar(100) | `"BMCRF_Doc_ajuste__c"` | varchar(255) | Doc ajuste | Picklist |
| installment_payment | varchar(100) | `"BMCRF_Inst_Payment__c"` | varchar(255) | Inst Payment | Picklist |
| invoice_type | varchar(100) | `"BMCRF_Invoice_Type__c"` | varchar(255) | Invoice Type | Picklist |
| order_type | varchar(100) | `"BMCRF_Order_Tyoe__c"` | varchar(255) | Order Type | Picklist OP/ON (SF typo "Tyoe") |
| pending_reason | varchar(100) | `"BMCRF_Pending_reason__c"` | varchar(255) | Pending reason | Picklist |
| reject_reason | varchar(100) | `"BMCRF_Reject_reason__c"` | varchar(255) | Reject reason | Picklist |
| sub_process | varchar(100) | `"BMCRF_Subprocess__c"` | varchar(255) | Sub Process | Picklist |
| producto | varchar(100) | `"BMCRF_Producto__c"` | varchar(255) | Producto | Picklist |
| area | text | `"BMCRF_Code_Area__c"` | varchar(255) | Area | Falls back to `"BMCRF_Area__c"` (formula, "Area (Deprecated)") |
| cbs_observation | text | `"BMCRF_CBS_Observation__c"` | varchar(255) | CBS Observation | SF Long Text, mirror 255 |
| computation_formula | text | `"BMCRF_Computation_Formula__c"` | varchar(255) | Computation Formula | Formula |
| expense_type | text | `"BMCRF_Code_Expense_Type__c"` | varchar(255) | Expense Type | Falls back to `"BMCRF_Expense_Type__c"` (formula, "Expense Type (Deprecated)") |
| description | text | `"BMCRF_Code_Description__c"` | text | Description | Falls back to `"BMCRF_Description__c"` (formula, "Description (Deprecated)") |
| admin_observation | varchar(255) | `"BMCRF_Admin_Observation__c"` | varchar(255) | Admin Observation | |
| approval_observation | varchar(255) | `"BMCRF_Approval_Observation__c"` | varchar(255) | Approval Observation | |
| attachment_name_before_change | varchar(255) | `"BMCRF_AttachmentName_before_change__c"` | varchar(255) | Attachment Name before change | |
| credit_note_comments | varchar(255) | `"BMCRF_Credit_Note_Comments__c"` | text | Credit Note Comments | |
| distribution_type | varchar(255) | `"BMCRF_Distribution_Type__c"` | varchar(255) | Distribution Type | |
| notes | varchar(255) | `"BMCRF_Notes__c"` | text | Notes | |
| observation | varchar(255) | `"BMCRF_Observation__c"` | varchar(255) | Observation | |
| reject_observation | varchar(255) | `"BMCRF_Reject_observation__c"` | varchar(255) | Reject observation | |
| client_email | varchar(255) | `"BMCRF_ClientEmail__c"` | varchar(255) | ClientEmail | Also the source email's from_address |
| admin_approved_date | timestamptz | `"BMCRF_Admin_Approved_Date__c"` | varchar(255) | Admin Approved Date | Date/Time as text |
| approval_date | timestamptz | `"BMCRF_Approval_Date__c"` | varchar(255) | Approval Date | Date/Time as text |
| cae_expiration_date | date | `"BMCRF_CAE_Expiration_Date__c"` | varchar(255) | CAE Expiration Date | Date as text |
| processed_date | timestamptz | `"BMCRF_Processed_Date__c"` | varchar(255) | Processed Date | Date/Time as text |
| rejection_date | timestamptz | `"BMCRF_Rejection_Date__c"` | varchar(255) | Rejection Date | Date/Time as text |
| due_date_invoice | date | `"BMCRF_Due_Date_Invoice__c"` | varchar(255) | Due Date Invoice | Date as text |
| cae_number | numeric | `"BMCRF_CAE_Number__c"` | numeric | CAE Number | |
| exchange_rate | numeric | `"BMCRF_Exchange_Rate__c"` | numeric | Exchange Rate | |
| payment_term | numeric | `"BMCRF_Payment_Terms__c"` | numeric | Payment Term | Formula (from the CUIT) |
| cantidad | numeric | `"BMCRF_Cantidad__c"` | numeric | Cantidad | |
| is_boortmal_invoice | boolean | `"BMCRF_Boortmal_Invoice__c"` | boolean | Boortmal Invoice | NULL -> false (same for every boolean below) |
| bu_employee_approver_done | boolean | `"BU_Employee_Approver_Done__c"` | boolean | BU Employee Approver Done | |
| is_distribution | boolean | `"BMCRF_Distribution__c"` | boolean | Distribution | |
| is_downloaded_invoice | boolean | `"BMCRF_Downloaded_Invoice__c"` | boolean | Downloaded Invoice | |
| has_po | boolean | `"BMCRF_Have_PO__c"` | boolean | Have PO | |
| is_high_priority | boolean | `"BMCRF_High_Priority__c"` | boolean | High Priority | |
| is_invoice_paid | boolean | `"BMCRF_Invoice_Paid__c"` | boolean | Invoice Paid | |
| need_approval | boolean | `"BMCRF_Need_Approval__c"` | boolean | Need Approval | |
| po_attached | boolean | `"BMCRF_PO_Attached__c"` | boolean | PO Attached | |
| vip_control_done | boolean | `"BMCRF_GP_VIPControlDone__c"` | boolean | VIP Control Done | |
| created_at | timestamptz | `"CreatedDate"` / `app_created_at` | timestamptz | - | Both written on create |
| updated_at | timestamptz | `"LastModifiedDate"` | timestamptz | - | Written by every app update. sf_fields.updated_at = LastModifiedDate, else CreatedDate |
| assigned_user_id | uuid -> app_auth.users | `"BMCRF_Assigned_User__c"` | varchar(255) | Assigned User | Lookup(User) in SF. The app stores `application_user.user_id::text` (name via `ufn_user_name`) |
| created_by | uuid | `app_created_by` | varchar(100) | - | actor uuid as text. created_by_name falls back to `"BMCRF_CreatedBy_Name__c"` (SF formula) |
| updated_by | uuid | - | - | - | NULL. `"LastModifiedById"` is a Salesforce id (no `app_updated_by` column) |
| process_id | uuid -> app.processes | `"BMCRF_Change_Process__c"` | varchar(255) | Change Process | Picklist text. View: process_name = this, process_id NULL |
| origin_city_id | uuid -> app.cities | `"BMCRF_Origin__c"` | varchar(255) | Origin | Picklist of provinces. View: origin_name = this, origin_city_id NULL |
| destination_city_id | uuid -> app.cities | `"BMCRF_Destination__c"` | varchar(255) | Destination | Picklist of provinces. View: destination_name = this, destination_city_id NULL |
| team_id | uuid -> app.teams ("the Stage") | - | - | - | No team column, so team_id / team_name are NULL. Candidates for the DB team: `"OwnerId"` / `"BMCRF_Current_Owner__c"` (owner queue) or `"BMCRF_GP_Stage__c"` (Stage picklist) |

## gpp.invoice_ccpps -> gp_ccpp

| Old column | Old type | LATAM_V2 column | LATAM_V2 type | Excel Field Label | Note |
|---|---|---|---|---|---|
| id | uuid | `"Id"` | varchar(18) | - | App rows get `ufn_new_record_id()` |
| invoice_id | uuid | `"BMCRF_Link_Invoice__c"` | varchar(18) | Link Invoice | FK -> `gp_invoice."Id"` |
| product | varchar(100) | - | - | - | Not in the SF object. NULL. No longer required |
| legal_doc_issuer | varchar(200) | - | - | - | NULL |
| status | varchar(50) | - | - | - | NULL. No longer required (Estado 1 / Estado 2 are separate fields, below) |
| value | numeric(18,2) | - | - | - | NULL |
| km | numeric(10,2) | - | - | - | NULL |
| tons | numeric(18,2) | - | - | - | NULL |
| unit_rate | numeric(18,2) | - | - | - | NULL |
| km_fc | numeric(10,2) | - | - | - | NULL |
| tons_fc | numeric(18,2) | - | - | - | NULL |
| third_jurisdiction | varchar(255) | `"BMCRF_3er_jurisdiccion__c"` | varchar(255) | 3er jurisdiccion | |
| ab | varchar(20) | `"BMCRF_AB__c"` | varchar(255) | AB | |
| aux | varchar(20) | `"BMCRF_Aux__c"` | varchar(255) | Aux | |
| bp | varchar(50) | `"BMCRF_BP__c"` | varchar(255) | BP | |
| closed_quantity | numeric | `"BMCRF_Cantidad_Cerrada__c"` | numeric | Cantidad Cerrada | |
| pending_quantity | numeric | `"BMCRF_Cantidad_Pendiente__c"` | numeric | Cantidad Pendiente | |
| total_quantity | numeric | `"BMCRF_Cantidad_Total__c"` | numeric | Cantidad Total | |
| cc | varchar(50) | `"BMCRF_CC__c"` | varchar(255) | CC | |
| cia | varchar(20) | `"BMCRF_CIA__c"` | varchar(255) | CIA | |
| withholding_code | varchar(255) | `"BMCRF_GP_Codigo_Retencion__c"` | varchar(255) | Codigo Retencion | |
| withholding_concept | varchar(255) | `"BMCRF_GP_Concepto_Retencion__c"` | varchar(255) | Concepto Retencion | |
| matching | varchar(20) | `"BMCRF_Cotejo__c"` | varchar(255) | Cotejo | |
| account | varchar(20) | `"BMCRF_Cuenta__c"` | varchar(255) | Cuenta | |
| cuit | varchar(20) | `"BMCRF_CUIT__c"` | varchar(255) | CUIT | Plain text here (not a lookup) |
| line_description | text | `"BMCRF_Descripcion_linea__c"` | varchar(255) | Descripcion linea | |
| receipt_detail | varchar(255) | `"BMCRF_Detalle_recepcion__c"` | varchar(255) | Detalle recepcion | |
| status1 | varchar(50) | `"BMCRF_Estado1__c"` | varchar(255) | Estado 1 | |
| status2 | varchar(50) | `"BMCRF_Estado2__c"` | varchar(255) | Estado 2 | |
| receipt_date | varchar(50) | `"BMCRF_Fecha_Recepcion__c"` | varchar(255) | Fecha Recepcion | Text(50) in SF |
| gcia | varchar(100) | `"BMCRF_GCIA__c"` | varchar(255) | GCIA | Picklist |
| name | varchar(100) | `"Name"` | varchar(255) | GP CCPP Name | Auto Number in SF. Saved as given |
| iibb_destination | varchar(100) | `"BMCRF_IIBBDES__c"` | varchar(255) | IIBBDES | Picklist |
| iibb_origin | varchar(100) | `"BMCRF_IIBBORI__c"` | varchar(255) | IIBBORI | Picklist |
| closed_amount | varchar(20) | `"BMCRF_Importe_Cerrado__c"` | numeric | Importe Cerrado | Excel says Text(20), but the mirror stores numeric. API keeps text; save rejects non-numbers (CA400) |
| line_amount | numeric | `"BMCRF_Importe_Linea__c"` | numeric | Importe Linea | |
| matched_amount | varchar(20) | `"BMCRF_Importe_Matcheado__c"` | numeric | Importe Matcheado | Same as closed_amount |
| pending_amount | numeric | `"BMCRF_Importe_Pendiente__c"` | numeric | Importe Pendiente | |
| order_total_amount | numeric | `"BMCRF_Importe_Total_Orden__c"` | numeric | Importe Total Orden | |
| vat | varchar(100) | `"BMCRF_IVA__c"` | varchar(255) | IVA | Picklist |
| line | numeric | `"BMCRF_Linea__c"` | numeric | Linea | |
| currency | varchar(10) | `"BMCRF_Moneda__c"` | varchar(255) | Moneda | |
| municipality | varchar(100) | `"BMCRF_MUN__c"` | varchar(255) | MUN | Picklist |
| order_number | varchar(20) | `"BMCRF_Nro_Orden__c"` | varchar(255) | Nro Orden | |
| receipt_number | varchar(20) | `"BMCRF_Recepcion__c"` | varchar(255) | Nro Recepcion | |
| observation | text | `"BMCRF_Observation__c"` | varchar(255) | Observation | SF Long Text, mirror 255 (longer text: CA400 'A value is too long for this field.') |
| origin_destination_drei | varchar(255) | `"BMCRF_Origen_destino_drei__c"` | varchar(255) | Origen-destino-drei | |
| owner_legacy_id | text | `"OwnerId"` | varchar(18) | Owner | Lookup(User,Group). Longer than 18 characters: CA400 |
| praclo | varchar(20) | `"BMCRF_PRACLO__c"` | varchar(255) | PRACLO | |
| praptd | varchar(20) | `"BMCRF_PRAPTD__c"` | varchar(255) | PRAPTD | |
| prdgl | varchar(50) | `"BMCRF_PRDGL__c"` | varchar(255) | PRDGL | |
| province | varchar(255) | `"BMCRF_Prov__c"` | varchar(255) | Prov | |
| pruorg | varchar(20) | `"BMCRF_PRUORG__c"` | varchar(255) | PRUORG | |
| suss | varchar(100) | `"BMCRF_SUSS__c"` | varchar(255) | SUSS | Picklist |
| tax_area | varchar(255) | `"BMCRF_GP_Tax_Area__c"` | varchar(255) | Tax Area | |
| order_type | varchar(20) | `"BMCRF_Tipo_Orden__c"` | varchar(255) | Tipo Orden | |
| receipt_type | varchar(20) | `"BMCRF_Tipo_Recep__c"` | varchar(255) | Tipo Recep | |
| take_line | varchar(100) | `"BMCRF_Tomar_Linea__c"` | varchar(255) | Tomar Linea | |
| unique_ccpp | varchar(255) | `"BMCRF_UniqueCCPP__c"` | varchar(255) | UniqueCCPP | External ID |
| user_legacy_id | varchar(50) | `"BMCRF_Usuario__c"` | varchar(255) | Usuario | Text(50) |
| fiscal_zone | varchar(100) | `"BMCRF_Zona_Fiscal__c"` | varchar(255) | Zona Fiscal | Picklist |
| created_by | uuid | `app_created_by` | varchar(100) | - | Acting user uuid as text (insert) |
| updated_by | uuid | - | - | - | NULL (no `app_updated_by`). Saves set `"LastModifiedDate"` |

## LATAM_V2 columns with no old counterpart

`gp_invoice`:
| Column | Excel Field Label | Used by the app |
|---|---|---|
| `"IsDeleted"` | - | Soft delete filter. Create writes false |
| `"CreatedById"`, `"LastModifiedById"` | Created By / Last Modified By | No (Salesforce user ids) |
| `"SystemModstamp"`, `"LastViewedDate"`, `"LastReferencedDate"` | - | No |
| `"BMCRF_CUIT_Formula__c"` | CUIT (formula = CUIT name) | cuit fallback. Written on create |
| `"BMCRF_Vendor_Name__c"` | Vendor Name (formula) | vendor_name fallback. Written on create |
| `"BMCRF_Invoice_Id__c"` | Invoice Id (formula = Name) | Written on create |
| `"BMCRF_IsManual__c"` | IsManual | Written true on create (view is_manual uses `"Id" LIKE 'APP%'`) |
| `"BMCRF_EmailSubject__c"`, `"BMCRF_EmailDescription__c"`, `"BMCRF_toEmailAddress__c"`, `"BMCRF_ccAddress__c"` | EmailSubject, EmailDescription, toEmailAddress, ccAddress | Rebuild the detail's source_email (subject, body_text, to_addresses, cc_addresses) |
| `"BMCRF_Concatenate_CUIT_Invoice_Number__c"` | Concatenate CUIT Invoice Number (formula) | No |
| `"BMCRF_GP_Stage__c"` | Stage | No (see team gap) |
| `"BMCRF_Current_Owner__c"` | Current Owner (formula = owner queue name) | No (see team gap) |
| `"BMCRF_is_CCPP_Linked__c"` | is CCPP Linked | No (not maintained by usp_gp_ccpp_save) |
| `"BMCRF_GP_AB_Number__c"` | AB Number (formula) | No |
| `"BMCRF_Area__c"`, `"BMCRF_Description__c"`, `"BMCRF_Expense_Type__c"` | Area / Description / Expense Type (Deprecated) | Fallbacks for sf_fields area / description / expense_type |
| `"BMCRF_CreatedBy_Name__c"` | CreatedBy Name (formula) | created_by_name fallback |
| `"BMCRF_Last_ModifiedBy_Name__c"` | Last ModifiedBy Name (formula) | No (updated_by_name stays NULL, README rule 5) |
| `"BMCRF_Attachment_ID__c"` | Attachment ID | No (no attachment table) |
| `"EmailNotificationCount__c"`, `"FirePendingEmailNotification__c"`, `"ScheduleTime__c"` | EmailNotificationCount, FirePendingEmailNotification, ScheduleTime | No |
| `app_deleted_by`, `app_deleted_at` | - | Soft delete filter |

`gp_ccpp`:
| Column | Excel Field Label | Used by the app |
|---|---|---|
| `"IsDeleted"`, `app_deleted_at`, `app_deleted_by` | - | Soft delete filter. Insert writes IsDeleted false |
| `"CreatedDate"`, `"LastModifiedDate"`, `app_created_at` | - | Written on insert / every save |
| `"CreatedById"`, `"LastModifiedById"`, `"SystemModstamp"`, `"LastActivityDate"` | - | No |
| `"BMCRF_Link_Invoice_CUIT__c"` | Link Invoice CUIT (formula) | No |
| `"BMCRF_Linked_Invoice__c"` | Linked Invoice Name (formula = invoice Name) | No (varchar(18) is too short for app invoice codes) |
