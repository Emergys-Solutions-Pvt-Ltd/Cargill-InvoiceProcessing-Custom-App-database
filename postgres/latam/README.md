# postgres/latam/ — the app on Salesforce-shaped invoice tables (LOCAL only)

Schema `latam` since 2026-12-23 (was built as a separate working schema and renamed to `latam`; H-PO-ALL-021). Brief H-OR-DB-013 (user decisions 2026-12-22). Local only until the hosted deploy.

## What it is
Schema `latam` = the `latam` tables the app keeps (`app_*`, `report*`, `invoice_*`, `sjo_erp_systems`) + one table per Salesforce object
with the Excel column names, **typed** from the Salesforce metadata export since 2026-12-22 (H-OR-DB-018: `varchar(18)` ids, `varchar(Length)`, `boolean`, `numeric(p,s)`, `date`, `timestamptz(0)`; long textareas and columns without metadata `text`; types in `mapping/latam-column-types.json`, rules in `shared/database mapping/LATAM-TYPE-PROPOSAL.md`) (`gp_invoice`, `gp_ccpp`, `sjo_invoice`, `rospbu_invoice`, `*_cuit`, `*_code_table`, ... and `sf_*`).
The tables are all in `tables/` (one file per table) and created by `postgres/deploy_schema.sql`. Data of an OLD-shape `latam` is moved by a separate migration (hosted deploy step), see `mapping/LATAM-OLD-TO-LATAM-MAP.csv`.

## How the app keeps working without code changes
| Piece | What |
|---|---|
| Companion tables `tables/{gp,sjo,rospbu}_invoice_app.sql` | One row per Salesforce invoice (key = Salesforce Id): app uuid id, `row_version`, module, team, assignee, created/updated by, source e-mail, external (ERP) reference; SJO/ROSPBU also claim number, origin/destination city, coding user, flow turn down (+ ROSPBU process). Filled by an AFTER INSERT statement trigger on the sheet table (`triggers/trg_latam_companions.sql`) and by `ufn_invoice_companion_backfill()` (run by the deploy). |
| Compatibility views `views/vw_<app>_invoices.sql` etc. | The old tables (`gpp_invoices`, child tables, CCPP, PO tables) as views with the **old column names, types and order** (+ `sf_id`), over the sheet table + companion. `INSTEAD OF` triggers write changes back (sheet columns cast to their types, companion columns) and the invoice audit log. A value longer than the Salesforce length gives CA400 `fieldErrors: { <old column>: 'Too long (max n characters)' }` (`ufn_lf_field_errors`). Every CA400 with `fieldErrors` also has `fieldErrorCodes: { <same key>: {code, params} }` for translation (`ufn_lf_field_error_detail`; catalog `shared/database mapping/FIELD-ERROR-CODES.md`, H-OR-DB-019). |
| Other objects `functions/`, `types/`, `views/`, `trigger_functions/`, `triggers/` | Copied from the former app layer with the removed table names replaced by the `vw_` views; 25 patches for vendors and row locks. Edit the files directly. |
| Helpers `functions/ufn_lf_*.sql`, `ufn_invoice_audit_record.sql`, `ufn_*_invoice_companion_add.sql` | Tolerant casts (`ufn_lf_try_*`: text forms, plus identity versions for typed columns), Salesforce lookup <-> app id resolution (users by `app_auth_users.sf_user_id`, teams by owner queue / name, master data by code or name), new Salesforce-style ids (`APP` + 15 characters). |
| `tables/app_auth_users.sql`, `functions/ufn_app_user_sf_id_fill.sql` | `sf_user_id` (unique) and `language` on `latam.app_auth_users`. Every user has an `sf_user_id`: users made in the app get `APP` + 15 base-62 characters (BEFORE INSERT trigger + one-time fill; user decision 2026-12-22), so user lookups always hold 18 characters. |
| Vendors | Each app's CUIT sheet: `vw_gpp_vendors` over `ros_cuit` (GP invoice lookup `bmcrf_cuit__c`, user decision 2026-12-22, H-OR-DB-015), `vw_sjo_vendors` / `vw_rospbu_vendors` over `sjo_cuit` / `rospbu_cuit`. A GP vendor/CUIT save repoints `bmcrf_cuit__c` and refreshes the formula copies `bmcrf_cuit_formula__c` / `bmcrf_vendor_name__c`; an unknown CUIT gives CA400 (GP key `cuit`; SJO `id_fiscal` too since H-OR-DB-018, `ufn_lf_cuit_sf_id_req`). `usp_lookup_get_all(p_app)` returns one app's vendors. |
| Child tables (not recreated) | Line items: SJO/ROSPBU from `<app>_code_table`, GP empty. Source e-mail: companion `source_email_id` -> `app_mailbox_emails`. External ref: companion `ext_*` columns (one per invoice). |

## Files marked `-- latam: HAND-WRITTEN`
Everything in this folder is edited directly (the one-shot generator is retired).

## Commands (local database only; every psql run needs the user's go-ahead)
```
psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/deploy_schema.sql        # creates / updates schema latam (idempotent)
psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/seed/seed.sql             # FRESH db only: apps, users, teams; then run deploy_schema.sql AGAIN (loads workflow reference data)
psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/latam/seed/dummy_invoices.sql   # dummy invoices (ids DMY...)
psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/latam/seed/reports.sql           # the 267 saved reports (GP / SJO / ROSPBU), insert-only
psql "<local conn>" -v ON_ERROR_STOP=1 -f postgres/latam/tests/test_latam_app.sql
```
`mapping/` holds snapshots of the design inputs (old->new column map CSV, old latam columns, sheet headers, `latam-column-types.json`). The generators are retired (archived in `shared/archive/latam-generator-retired/`).

## Known differences from latam (accepted or open; see H-DB-OR-015)
- Saves with no Salesforce field are not stored: SJO `general_comment`, `second_invoice_number`; ROSPBU `second_invoice_number`, `tipo_operacion` (user: return NULL for now).
- SJO / ROSPBU `credit_note` is read from Tipo de documento (read-only); `station_id` NULL for SJO / ROSPBU (Salesforce has a country, not a station).
- GP CCPP `product` / `status` etc. have no Salesforce field (saves still require Product / Status, values not stored).
- One external (ERP) reference per invoice. The invoice audit runs in the views' write triggers (no AFTER trigger on a table).
- PO number / PO imputation views are read-only (only reports read them).
