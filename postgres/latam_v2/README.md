# LATAM_V2 port — contract

The app moves from the schemas `app`, `app_auth`, `gpp`, `sjo`, `rospbu` to the single schema `"LATAM_V2"`
(a Salesforce mirror owned by the DB team). This folder holds the **app's own objects** in that schema:
functions (`usp_*`, `ufn_*`), result types (`udt_*`) and compatibility views (`vw_*`).
It never creates, alters or drops a LATAM_V2 **table** and never writes data rows.

Deploy: `node postgres/tools/deploy-latam-v2.cjs` (runs `postgres/deploy_latam_v2.sql` file by file in one
transaction through `pg`; there is no `psql` on the dev machines). Every object file is idempotent
(`CREATE OR REPLACE` / `DROP … IF EXISTS` then `CREATE`).

## Rules every ported function follows

1. **Same API shape as before.** Same parameter names and the same result column names/order as the old
   function, so the backend DAL keeps its `*Result` interfaces. Only these types change:
   invoice / CCPP ids are `varchar(18)` (Salesforce `"Id"`) instead of `uuid`.
2. **Names.** Common functions keep their old name in `"LATAM_V2"` (e.g. `"LATAM_V2".usp_user_list`).
   Per-BU functions get the BU in the name: `usp_gp_invoice_list`, `usp_sjo_invoice_list`,
   `usp_rospbu_invoice_list` (`gp` = old `gpp` schema).
3. **Modules = applications.** LATAM_V2 has no `app_modules`; a module is a row of `application_master`:

   | app_code | module slug (URL) | invoice_prefix | old db_schema (backend `AppSchema`) |
   |---|---|---|---|
   | GP | `GP` | `GP` | `gpp` |
   | SJO | `sjo` | `SJO` | `sjo` |
   | ROSPBU | `rospbu` | `ROSPBU` | `rospbu` |

   `p_module_id` = `application_master.app_id`. Helpers: `ufn_module_slug`, `ufn_module_schema`.
4. **Invoice id / code.** id = `"Id"` (varchar 18), invoice_code = `"Name"`. New rows made by the app get
   `"LATAM_V2".ufn_new_record_id()` (`'APP'` + 15 random base-62 chars, so they never clash with Salesforce ids).
5. **Who / when.** The actor is `"LATAM_V2".ufn_current_user_id()` (the backend sets `app.user_id`).
   Created: `app_created_by = actor::text`, `app_created_at`, `"CreatedDate"`. Updated: `"LastModifiedDate" = now()`.
   `"CreatedById"` / `"LastModifiedById"` are `varchar(18)` and cannot hold an app user uuid, so they stay NULL
   and `updated_by` / `updated_by_name` come back NULL (gap reported to the DB team: no `app_updated_by`).
   Salesforce user lookup columns that are `varchar(255)` (e.g. `BMCRF_Assigned_User__c`) store `application_user.user_id::text`.
6. **Soft delete.** Rows with `app_deleted_at IS NOT NULL` or `"IsDeleted"` true are invisible.
   Deleting sets `app_deleted_at = now()`, `app_deleted_by = actor::text`.
7. **Features without a LATAM_V2 table** (attachments, line items, invoice audit log, mailbox / inbox,
   integrations / sync jobs, password login, states / cities / processes): not ported. Detail results return
   `attachments = '[]'`, `line_items = '[]'`; the backend answers those routes with HTTP 501
   "… is not implemented yet". The invoice "source email" is rebuilt from the email columns on the invoice row.
8. **Errors** as before: `RAISE EXCEPTION '<message>' USING ERRCODE = 'CA400' | 'CA404' | 'CA409'`.
9. **Status** = the BU's status picklist column (GP `BMCRF_Status__c`, SJO `SJO_Estado__c`,
   ROSPBU `ROSPBU_Estado__c`); allowed values come from `picklist_value_master`.

## Files
- `common/` shared helpers and types, apps/modules, users, settings, teams, lookups, master data, reports/views.
- `gp/`, `sjo/`, `rospbu/` per-BU compatibility view `vw_<bu>_invoice_summary` + invoice / CCPP / fields functions.
- `mapping/` old column → LATAM_V2 column → Excel label, one file per BU.
