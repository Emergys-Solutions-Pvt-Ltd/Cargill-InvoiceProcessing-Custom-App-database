# PostgreSQL schema (Supabase)

> **2026-12-23: the invoice tables described below (`gpp_invoices`, `sjo_invoices`, `rospbu_invoices`, their child tables, `gpp_po_*`, `gpp_invoice_ccpps`) no longer exist as tables.** The invoice data now lives in Salesforce-shaped sheet tables (`gp_invoice`, `sjo_invoice`, `rospbu_invoice`, `sf_*`, ...) with `*_invoice_app` companions; the old names remain as read/write **views** (`vw_gpp_invoices` ...) and the `usp_*` API is unchanged. See `postgres/latam/README.md`. The rest of this file is the older design description and is only partly current.

> **Single schema `latam`** (named `latam_v3` until 2026-12-18): everything lives in ONE schema, **`latam`**. The old schemas (`app`, `app_auth`, `gpp`, `sjo`, `rospbu`, `"LATAM_V2"`) are
> not created or changed by `deploy_schema.sql` any more; they stay in the database untouched, side by side, until the team drops them.
> The table below describes the repo folders; the names in `latam` carry the old schema as a prefix:
> `app.teams` -> `latam.app_teams`, `app_auth.users` -> `latam.app_auth_users`, `gpp.invoice_line_items` -> `latam.gpp_invoice_line_items`,
> `gpp.usp_invoice_list` -> `latam.usp_gpp_invoice_list` (same for `sjo` / `rospbu`; `vw_<app>_invoice_summary`, `udt_<app>_invoice_*`).
> Unchanged names: the report tables and `usp_report_*` / `usp_invoice_view_*` (`"LATAM_V2"` -> `latam`), all common `usp_*` / `ufn_*` / `udt_*` (they only change schema),
> objects that already contain the app (`gpp_invoices`, `ufn_invoice_sjo_fields` ...). ONE `latam.invoice_attachments` for all apps (`app_code` = gpp | sjo | rospbu, no FK to the invoice tables).
> Complete old -> new list: `shared/project-details/latam-v3/NAME-MAP.csv`. `applications.db_schema` keeps its values (gpp | sjo | rospbu) and now means "app key / name prefix".
> The audit trigger gets the app key as its argument (`TG_ARGV[0]`). Data: `migrations/migrate_to_latam_v3.sql` copies the old schemas into `latam`
> (`psql -f deploy_schema.sql`, then `psql -f migrations/migrate_to_latam_v3.sql`; `-v reload=1` to run it again; old schemas are only read).
> No role restrictions yet (functions stay executable by PUBLIC, as before).
> The one-time migrations of old databases (`ids_to_uuid`, `repoint_legacy_fks`, `widen_status_codes`, `rospbu_*`, `cancel_rule_starting_status`) are not part of the v3 deploy.
> The text below still says `app.`, `gpp.` ... in places: read it with the prefix rule above.

One PostgreSQL schema per module. Supabase exposes only `public` through its auto-generated REST API,
so these tables (including password hashes) are reachable only through the backend.

| Schema | Module (folder) | Objects |
|---|---|---|
| `app` | common (`common/`) | apps, master data, vendors / stations, integrations, lookups; shared result types |
| `app_auth` | auth (`auth/`) | users, user_applications, vw_user_summary, usp_user_* |
| `gpp` | GPP (`gpp/`) | **gpp_invoices** (+ legacy SF columns) and its child tables, invoice_ccpps, usp_invoice_* / usp_ccpp_* |
| `sjo` | SJO (`sjo/`) | **sjo_invoices** (+ SJO columns) and its child tables, erp_systems, usp_invoice_* / usp_invoice_sjo_fields_save |
| `rospbu` | ROSPBU (`rospbu/`) | **rospbu_invoices** and its child tables, usp_invoice_* |

The auth schema is `app_auth`, not `auth`: Supabase reserves `auth` for Supabase Auth (it has its own
`auth.users`). Objects reference each other schema-qualified (`app_auth.users`, `gpp.invoice_ccpps`, ...).

**Keys are uuids.** Every table's `id` (and every column that references one) is `uuid DEFAULT
gen_random_uuid()`; the API and the frontend pass ids around as strings. External ids (SAP / OnBase
keys, `invoice_code`) are unchanged. Databases deployed with integer keys are converted by
`deploy_schema.sql` itself through `migrations/ids_to_uuid.sql`: it adds uuid columns,
remaps every foreign key (and the ids inside `integration_profiles.profile_stats`), recreates the
constraints and indexes, then swaps the columns (so on such a database `id` is the last column).
It is a no-op once no integer keys remain. Sign-in tokens issued before the conversion carry an
integer subject and are rejected: users sign in again.
Master-data lists record their table's schema in `app.master_data_entities.schema_name` (erp-systems: sjo).

```
postgres/
  deploy_schema.sql      Create OR update the schema: one transaction, safe to re-run, never drops data;
                         the only entry point, it includes latam/** in dependency order
  reset_schema.sql       DESTRUCTIVE: DROP SCHEMA latam CASCADE, then deploy (dev / demo only)
  latam/              mirrors the Postgres catalog of schema latam: FLAT folders, one object per file,
                         file name = object name (e.g. functions/usp_gpp_invoice_list.sql)
    extensions/          (none today)
    types/               udt_*.sql           composite types (udt_*_input requests, udt_*_result responses)
    tables/              <table>.sql         a table with its own indexes, constraints and guarded UPGRADES
    views/               vw_*.sql
    materialized_views/  (none today)
    functions/           usp_*.sql, ufn_*.sql   (non-trigger functions; usp_<app>_* = per-app)
    procedures/          (none today: all usp_* are functions; see its README.md)
    trigger_functions/   ufn_invoice_audit_trigger.sql, ufn_workflow_config_audit.sql
    triggers/            trg_*.sql           CREATE TRIGGER files (deployed last: the functions are dropped and
                         recreated on every run, which drops the triggers)
    sequences/           (none today)
  seed/                  seed.sql (demo data), seed_master_data.sql, seed_source_emails.sql, generated seed_<app>_*.sql,
                         and the reference data included by deploy_schema.sql (workflow / field access / report reference)
  migrations/            one-time data moves (migrate_to_latam_v3.sql, ids_to_uuid, ...); never part of the deploy
  tests/                 test_<area>.sql
  dev/                   dev-only test data and logins (workflow_test_*.sql)
  docs/                  extra notes (rospbu-fields.md)
  tools/                 generate-app-invoice-sql.cjs, templates/ (one template per generated object), patch_users_team*.sql
```

Old path -> new path for every moved file: `shared/project-details/latam-v3/DB-PATH-MAP.csv`.
`deploy_schema.sql` lists every file explicitly, in dependency order (tables first; table numbers are no longer in file names).

## Running

psql's `\ir` resolves includes relative to the script, so you can run these from any directory.
Put the password in `PGPASSWORD` (or `~/.pgpass`), never on the command line:

```bash
export PGPASSWORD='<password>'
psql "host=<host> port=5432 dbname=postgres user=<user> sslmode=require" -f database/postgres/deploy_schema.sql
```

Fresh database with demo data (demo logins use the password `password`):

```bash
psql "<connection>" -f database/postgres/reset_schema.sql
psql "<connection>" -f database/postgres/seed.sql
```

## Request / response types

| SQL Server original | PostgreSQL equivalent |
|---|---|
| Table-valued parameter `dbo.udt_IdList` / `udt_CodeList` | Native arrays `integer[]` / `text[]` |
| TVP `dbo.udt_InvoiceInput` | `jsonb` array, converted with `jsonb_populate_recordset(NULL::app.udt_invoice_input, …)`, so the type still defines the columns |
| Result set shaped by a `udt_*Result` table variable | `RETURNS SETOF app.udt_*_result` / `RETURNS app.udt_*_result` |
| Several result sets (page info + rows) | One set: list types carry `total_items, total_pages, page, page_size` on every row |
| Four result sets for invoice detail | One row of `udt_invoice_detail_result`: `invoice` plus `attachments`, `line_items` and `ccpps` as JSON built from the typed rows |

| Function | Parameters | Returns |
|---|---|---|
| `usp_application_list` | `p_codes text[]`, `p_filter_by_codes` | `SETOF udt_application_result` |
| `usp_app_module_get_by_slug` | `p_slug` | `SETOF udt_app_module_result` |
| `usp_user_get_for_login` | `p_login` (email or username, case-insensitive) | `SETOF udt_user_login_result` |
| `usp_user_get_by_id` | `p_user_id`, `p_active_only` | `SETOF udt_user_result` |
| `usp_user_touch_last_login` | `p_user_id` | `udt_row_count_result` |
| `usp_user_list` | `p_search`, `p_app_code`, `p_role`, `p_page`, `p_page_size` | `SETOF udt_user_list_result` |
| `usp_user_create` | user fields, `p_app_codes text[]` | `udt_user_result` |
| `usp_user_update` | `p_user_id`, optional fields, `p_app_codes text[]` (NULL = keep) | `udt_user_result` |
| `usp_invoice_list` | `p_module_id`, `p_search`, `p_status`, `p_page`, `p_page_size`, `p_process_id` (optional, NULL = all processes) | `SETOF udt_invoice_list_result` |
| `usp_invoice_get_by_code` | `p_invoice_code` | `SETOF udt_invoice_detail_result` |
| `usp_invoice_create_batch` | `p_module_id`, `p_created_by`, `p_invoices jsonb` | `SETOF udt_code_result` |
| `usp_invoice_update_status` | `p_invoice_code`, `p_status` | `udt_row_count_result` |
| `usp_attachment_get_by_id` | `p_attachment_id` | `SETOF udt_attachment_result` |
| `usp_ccpp_list` | `p_invoice_code` | `SETOF udt_ccpp_result` |
| `usp_ccpp_save` | `p_invoice_code`, `p_user_id`, `p_product`, `p_status`, `p_id` (NULL = add), optional legacy SF fields | `udt_ccpp_result` |
| `usp_team_list` | – | `SETOF udt_lookup_value_result` |
| `usp_app_settings_get` | `p_module_id` | `udt_app_settings_result` |
| `usp_app_settings_save` | `p_module_id`, optional settings, `p_updated_by` | `udt_app_settings_result` |
| `usp_team_member_list` | `p_module_id`, `p_team`, `p_search`, `p_page`, `p_page_size` | `SETOF udt_team_member_list_result` |
| `usp_team_member_add` | `p_module_id`, `p_name`, `p_email`, `p_alias`, `p_team` | `udt_team_member_result` (a user may be in several teams; CA409 only for the same team twice) |
| `usp_app_member_list` | `p_module_id`, `p_team_id`, `p_role_code`, `p_search`, `p_page`, `p_page_size` | `SETOF udt_app_member_list_result` (one row per team link, with team and workflow roles) |
| `usp_team_member_remove` | `p_module_id`, `p_member_ids integer[]` | `udt_row_count_result` |
| `usp_lookup_get_all` | – | `udt_lookups_result` (incl. active statuses with colors) |
| `usp_user_delete` | `p_user_id`, `p_deleted_by` | `udt_row_count_result` |
| `usp_master_data_entities` | – | `SETOF udt_master_data_entity_result` |
| `usp_master_data_list` | `p_entity`, `p_search`, `p_parent_id`, `p_include_inactive`, `p_page`, `p_page_size` | `SETOF udt_master_data_list_result` |
| `usp_master_data_options` | `p_entity`, `p_parent_id` | `SETOF udt_master_data_option_result` |
| `usp_master_data_save` | `p_entity`, `p_id` (NULL = create), code, name, description, parent, color, order, active | `udt_master_data_result` |

### Invoices: one table set per app

There is no common invoice table. Each app has its own invoices table in its schema -
`gpp.gpp_invoices`, `sjo.sjo_invoices`, `rospbu.rospbu_invoices` - with its own child tables
(`<app>.invoice_line_items`, `invoice_source_emails`, `invoice_attachments`, `invoice_external_refs`)
and its own functions (`<app>.usp_invoice_list`, `usp_invoice_get_by_code`, `usp_invoice_create_batch`,
`usp_invoice_update_details` / `_status`, `usp_invoice_send_to_previous_team`, `usp_attachment_*`,
`usp_sync_invoice_apply`, `usp_integration_invoices_without_attachment`) and `<app>.vw_invoice_summary`.
Invoice codes and attachment ids are unique **per app**; `app.applications.db_schema` maps each app to
its schema.

- **Common core columns** (identical in every app table): code, module, vendor / CUIT, station, invoice
  numbers and dates, amounts, status (FK to `app.statuses`), reception dates, and the workflow fields of
  the Invoice Details page (process, origin / destination, team = "Stage", assigned user, claim, additional
  info, FileNet id, created / updated by).
- **App columns**: `gpp_invoices` also holds the legacy Salesforce "GP Invoice" fields (returned as
  `sf_fields`); `sjo_invoices` holds the SJO fields (country, BU, ERP, ID Fiscal, A.B. Number / Name,
  Flow Turn Down / Critical Vendor / Urgent Invoice - NULL until saved, returned as `sjo_fields`).
  CCPP rows (`gpp.invoice_ccpps`) belong to GPP invoices only.
- **Shared shapes** stay in `app`: `udt_invoice_result`, `udt_attachment_result`, `udt_line_item_result`,
  `udt_invoice_email_result`; each app has its own `udt_invoice_input` / `_list_result` / `_detail_result`.
- **Generated, not copied**: the per-app SQL is written once in `tools/templates/<folder>/<name>.sql.tpl` (one template per object)
  (placeholders `{{S}}` schema, `{{T}}` table, sections `{{#sjo}}...{{/sjo}}`) and generated into
  `latam/<folder>/` (and `seed/`) by `node database/postgres/tools/generate-app-invoice-sql.cjs` (`--check` fails
  when the generated files are out of date). Edit the templates, then regenerate and deploy.
- **Integrations**: `app.usp_sync_page_apply` keeps the job, counters, errors and watermark and calls
  the profile module's `<app>.usp_sync_invoice_apply` for each row. A new synced invoice starts in the app's initial workflow state
  (the profile's `default_status` only applies to an app without one). An empty `onlyWhenStatusIn` in the cancellation rule
  means that starting status.
- **Mailbox tables**: `app.mailbox_emails.invoice_id` (uuid) has no foreign key, because an email can
  belong to an invoice of any app; the per-app `invoice_source_emails` tables hold the real links.

### Configuration (master data)

Countries, states (per country), cities (per state), business units, teams (queues), statuses and
processes share one column set: `code, name, description, sort_order, is_active`. States and cities
also have a parent column, and statuses a pill `color`. `app.master_data_entities` lists them. The
`usp_master_data_*` functions build their SQL from that registry with `%I` quoting, so they only
ever touch these tables. Deleting an item that is still referenced (a country with states, a team
with members, a status used by invoices) raises `CA409`; deactivate it instead.

**Statuses drive invoices**: `invoices.status` references `statuses.code` (`ON UPDATE CASCADE`),
replacing the old fixed CHECK list. Invoice functions accept any active status, matched
case-insensitively. The four core statuses are created by `latam/tables/app_statuses.sql`.

**Picklists** (`app_picklist_master`, `app_picklist_value_master`; seed `seed/picklist_reference.sql`): the fixed value lists of
the Salesforce fields, per application. A picklist is identified by application + Salesforce object + field API name
(for example GP + `GP-Invoice` + `BMCRF_Status__c`); invoice columns store the plain value text, there is no foreign key to them.
`LOOKUP_MASTER` picklists name another master in `domain_code` (COUNTRY, BUSINESS_UNIT, ERP, CURRENCY) and have no value rows.
Deleting a picklist deletes its values; an application with picklists cannot be deleted. Tests: `tests/test_picklists.sql`.

**Errors**: functions `RAISE` with custom SQLSTATEs `CA400`, `CA404` and `CA409`. The backend
maps them to HTTP 400/404/409 and returns the message, which is written to be shown to users.
Emails, usernames and search text are compared case-insensitively.

**Calling** (named notation, so argument order does not matter):

```sql
SELECT * FROM app_auth.usp_user_list(p_search => 'vazquez', p_page => 1, p_page_size => 5);
SELECT * FROM app.usp_invoice_create_batch(p_module_id => 1, p_created_by => 1,
  p_invoices => '[{"row_no":1,"invoice_code":"INV-GP-9001","vendor_name":"Molinos Agro S.A.",
                   "cuit":"30-50001234-9","amount":100,"status":"Pending","reception_date":"2026-10-21"}]');
```

### Legacy Salesforce fields (GP Invoice Detail page)

58 fields from the legacy Salesforce "GP Invoice" object with no other home (e.g. `po_number`,
`cae_number`, `jde_number`, `is_high_priority`, `pending_reason`) are columns of `gpp.gpp_invoices`
(formerly the 1:1 table `gpp.invoice_sf_fields`). `gpp.usp_invoice_get_by_code` returns them as
`sf_fields` (`gpp.udt_invoice_sf_fields_result`). No write path exists yet.

### SJO invoice fields (SJO Invoice Processing: list, Create / Bulk Upload, Invoice Details)

Country, BU and ERP (FKs to `app.countries`, `app.business_units` and the master-data list
`sjo.erp_systems` - Configuration > ERP Systems, `30_erp_systems.sql`), ID Fiscal, A.B. Number / A.B.
Name and the Flow Turn Down / Critical Vendor / Urgent Invoice flags are columns of `sjo.sjo_invoices`
(formerly the 1:1 table `sjo.invoice_sjo_fields`). Invoice ID is `invoice_code`, Assign To is
`assigned_user_id`. A new invoice starts in an initial workflow state of its application (`app.workflow_states.is_initial`; GP `None`, SJO / ROSPBU `Indexing`); no status = that state, another status = CA400. `sjo.usp_invoice_create_batch` requires country / BU / ERP (code or name) and
`id_fiscal` (vendor / CUIT / amount optional); `sjo.usp_invoice_list` (column `sjo_fields`, searchable
by ID Fiscal / A.B.) and `sjo.usp_invoice_get_by_code` return them via `sjo.ufn_invoice_sjo_fields`;
`sjo.usp_invoice_get_by_code` also returns column `sjo_details` (`sjo.ufn_invoice_sjo_details`, type `sjo.udt_invoice_sjo_details_result`: 27 stored detail values, users as `{id, name}`; detail only, not in the list) (H-PO-PD-008); `sjo.usp_invoice_sjo_fields_save` is the Invoice Details "Save". `seed/seed_master_data.sql` adds the
Central American countries, BU `CFN` and ERPs `JDE` / `SAP`.

### CCPP tab (GP Invoice Detail page)

`gpp.invoice_ccpps` (one invoice → many rows) already backed the `ccpps[]` array embedded in
`usp_invoice_get_by_code`'s response (used for "is CCPP Linked" and the per-row `product`). Its
UPGRADES section adds 52 more fields from a separate legacy Salesforce "GP CCPP" object (a
55-field export reconciled against this table 2026-11-02 - `../shared/handoffs/database.md`; 3
fields not carried over: the invoice link itself and two SF formulas derivable via the FK) so the
new CCPP tab (its own view/update/add screen, distinct from the unchanged Details tab) has a real
table to read and write, rather than overlapping with a second new table. `created_by` / `updated_by`
are real FKs to `app_auth.users`, same pattern as on the invoice tables; `owner_legacy_id` / `user_legacy_id`
are raw legacy ids (SF `Owner` is a polymorphic `Lookup(User,Group)`; SF `User` is plain text
despite the name). `invoice_id` references `gpp.gpp_invoices` (CCPP is GPP only). `usp_ccpp_list` lists an invoice's rows;
`usp_ccpp_save` adds (`p_id` NULL) or updates one row, requiring only `p_product` and `p_status`.

### Invoice integrations (Settings > SAP Configuration)

Tables `23_integrations` … `28_integration_audit_log` hold integration settings (provider-specific
JSON, encrypted secret), extraction profiles (target module, mapping, cursor), the sync job queue +
history, record-level errors, `invoice_external_refs` (unique `(source_system, external_key)`: one
invoice per source document) and the audit log. Functions `usp_integration_*` / `usp_sync_*` in `latam/functions/`:

| Function | Purpose |
|---|---|
| `usp_integration_list` / `_get` / `_save` / `_delete` | Configuration CRUD (`_save` replaces the profiles; `version` for concurrency) |
| `usp_integration_set_secret` / `_get_secret` | Encrypted credentials (ciphertext only; never returned by `_get`) |
| `usp_integration_due_list` / `_set_next_run` | Scheduler |
| `usp_sync_job_enqueue` / `_claim` / `_heartbeat` / `_finish` / `_release` / `_cancel` / `_recover_stale` | Job queue (one active job per integration; claim with `SKIP LOCKED`) |
| `usp_sync_page_apply` | Idempotent upsert of one page: row savepoints, counters, errors and cursor in one transaction; never overwrites status / team / assignee |
| `usp_sync_job_list` / `_get`, `usp_sync_error_add` / `_list`, `usp_integration_summary` | History, errors, dashboard |
| `usp_integration_profile_reset_cursor`, `usp_integration_purge_history`, `usp_integration_audit_add` | Full re-sync, retention, audit |
| `usp_integration_invoices_without_attachment` | ECM providers (OnBase): which invoices still need their source document attached |

`tests/test_integrations.sql` exercises them inside a rolled-back transaction.

### Workflow configuration and status engine (phase 1)

Workflow engine (`app_workflow_*` tables, `usp_workflow_*` / `usp_invoice_transition` in `latam/`): every status move of every app (GP, SJO, ROSPBU) is decided by configuration rows and
enforced by one function, `app.usp_invoice_transition`. `app.teams` / `app.statuses` / `app.processes` stay the global
vocabulary; per-application tables (`50` … `60`) add the workflow:

| Table | Holds |
|---|---|
| `workflow_settings` | per app: `access_version` (config cache key, bumped by trigger on any config change), `always_offer_current_status` |
| `application_teams`, `application_processes` | which global teams / processes (GP processes, SJO-ROSPBU invoice types) an app uses |
| `workflow_roles` | TEAM (team members), ASSIGNEE (invoice's assigned user or `invoice_assignees`), SUPER_USER, ANY_USER, SYSTEM; `precedence` |
| `workflow_states` | statuses (kind STATUS = `invoices.status`) and GP stages (kind STAGE = `gpp_invoices.stage`) enabled per app |
| `workflow_guards` | conditions (`CODING_COMPLETE`, `VIP_CONTROL_DONE`, `DOCUMENT_NUMBER`, ...): payload key or invoice column |
| `workflow_transitions` | role x from status x process x path x country x owner team -> to status (+ stage), action, guards, next team, assignee required / cleared, flags, `source_ref` |
| `field_access_rules` | app x screen x field x role x status x `condition` (jsonb: process / status / ownerTeam / fieldSet / fieldEmpty / fieldIn / not; shape in the table file) -> EDITABLE / READ_ONLY / HIDDEN / REQUIRED; `source` (page_logic / layout / admin), `source_ref`, `source_note`, `is_provisional` |
| `field_access_screens` | default access per app x screen for fields no rule matches (no row = READ_ONLY; GP `invoice_details` = HIDDEN) |
| `field_access_fields` | field catalog per app x screen (`ui_field_id` -> `field_key`): `usp_field_access_get` returns every catalog field |
| `invoice_assignees` | per-invoice Coding User / Approval User / Usuario de la BU |
| `invoice_status_history` | one row per move (from / to status, stage, team, transition, role, actor, comment) |
| `workflow_config_audit` | every insert / update / delete on the config tables (actor from `SET LOCAL app.user_id`) |

Every invoice table has `row_version` (optimistic lock; every write adds 1); `gpp_invoices` has `stage`; `rospbu_invoices`
has `flow_turn_down`. Status codes are `varchar(60)` (`migrations/widen_status_codes.sql`).
`p_app` is an application code (case-insensitive) or an active module slug (exact).

| Function | Purpose |
|---|---|
| `usp_workflow_options_get(p_app, p_invoice_id, p_user_id)` | Status options of a user on an invoice (first role by precedence with matching rows; current status always offered) |
| `usp_invoice_transition(p_app, p_invoice_id, p_transition_id, p_to_status, p_user_id, p_payload, p_expected_version)` | The engine. CA400 not allowed / guard or assignee missing / invoice closed (closed statuses are final, except rules with `reopens_closed`: ROSPBU Super User Rejected / Completed -> Pending VIP), CA404 not found, CA409 stale version |
| `usp_field_access_get(p_app, p_invoice_id, p_user_id, p_screen)` | Field access: conditions evaluated on the invoice; most specific rule wins (role + status, role, status, neither; then more condition keys; a Super User's own rule before the inherited team rule). Every configured field of the screen is returned; `is_default = true` = no rule matched (READ_ONLY). Fields with no rule at all are not returned (READ_ONLY) |
| `usp_invoice_status_history_list(p_app, p_invoice_id)` | Status history, oldest first |
| `usp_invoice_assignee_set(p_app, p_invoice_id, p_role_code, p_assignee_user_id, p_user_id)` | Set / clear a per-invoice assignee. Actor must be an Admin or hold a non-ANY_USER role with a current option on the invoice (else CA400) |
| `usp_workflow_settings_get(p_app)` | `access_version` for caching |
| `usp_application_team_list` / `_save`, `usp_application_process_list` / `_save` | Teams / processes of an app (processes return `udt_application_process_result`, with `is_active`) |
| `usp_workflow_role_list` / `_save`, `usp_workflow_state_list` / `_save` | Roles, statuses / stages |
| `usp_workflow_transition_list` / `_save`, `usp_field_access_rule_list` / `_save` | Transitions, field access (paged lists) |
| `usp_workflow_config_set_active(p_app, p_entity, p_id, p_is_active, p_user_id)` | Soft delete (team, process, role, state, transition, field_access). For `process`, `p_id` = the process id from `usp_application_process_list` |
| `usp_workflow_config_audit_list(p_app, p_page, p_page_size)` | Config change log |

Save functions take a `jsonb` matching the `udt_*_input` type; `id` NULL = create, keys left out keep their value.
Reference data (`seed/workflow_reference_{gp,sjo,rospbu}.sql`, from the BRD sections 5.3 / 5.4.7 / 5.6)
is insert-only and runs in every deploy; it is skipped for an application that does not exist yet (on a fresh database run
the deploy again after `seed/seed.sql`). `{gpp,sjo,rospbu}.usp_invoice_update_status` and `usp_invoice_send_to_previous_team`
are **deprecated** (no role / team check): use `app.usp_invoice_transition`. `tests/test_workflow_engine.sql` covers it.
GP field access rules (Salesforce page logic, provisional): `seed/field_access_reference_gp.sql`, GENERATED by
`../shared/tools/gp-field-access-seed.py` (label map `../shared/project-details/field-access/GP-field-map.csv`); insert-only like the
workflow reference data. Tests: `tests/test_field_access.sql`.
GP Invoice Details save: `gpp.usp_invoice_update_fields(p_invoice_code, p_fields jsonb, p_updated_by, p_expected_version)`
(`latam/functions/usp_gpp_invoice_update_fields.sql`, hand-written, GP only): patch of ~45 whitelisted columns + `cuit` (re-points `vendor_id`), field access checked in the
database (Admin passes), REQUIRED for sent fields, CA400 with `DETAIL = {"fieldErrors": {...}}`, CA409 stale version.
Tests: `tests/test_invoice_update_fields.sql`. SJO / ROSPBU keep `usp_invoice_update_details`.
GP field visibility per team (Salesforce page blocks): `seed/field_access_visibility_gp.sql`, GENERATED by
`../shared/tools/gp-visibility-seed.py` (catalog of the 108 GP detail fields, default HIDDEN, READ_ONLY / HIDDEN rules per team;
extract `../shared/project-details/field-access/GP-visibility-by-team.csv`). Tests: `tests/test_field_visibility_gp.sql` (generated too).
SJO the same way (H-OR-DB-007): `field_access_reference_sjo.sql` + `field_access_visibility_sjo.sql` GENERATED by
`../shared/tools/sjo-field-access-seed.py` / `sjo-visibility-seed.py` (shared logic `fa_rules_lib.py`, `fa_visibility_lib.py`, `gp_vf_parse.py`);
ROSPBU invoices also hold of_number, of_approver_1_id..10_id, benef_alternativo(_name), payment_term (H-PO-PD-010); `rospbu.usp_invoice_get_by_code` also returns last column `rospbu_details` (`rospbu.ufn_invoice_rospbu_details`, 45 stored values, users `{id, name}`, detail only; H-PB-PD-001). ROSPBU (H-PO-PD-009): rules `field_access_reference_rospbu.sql` + visibility `field_access_visibility_rospbu.sql` (both GENERATED by `shared/tools/rospbu-*-seed.py`), save `rospbu.usp_invoice_update_fields` (`latam/functions/usp_rospbu_invoice_update_fields.sql`, same contract incl. "cuit"), logins `dev/workflow_test_logins_rospbu.sql`, tests `test_field_visibility_rospbu.sql` (generated) + `test_invoice_update_fields_rospbu.sql`; SJO save `sjo.usp_invoice_update_fields` (`latam/functions/usp_sjo_invoice_update_fields.sql`, same contract as the GP one); tests `test_field_visibility_sjo.sql` (generated),
`test_invoice_update_fields_sjo.sql`. Local test logins: `dev/workflow_test_logins_{gp,sjo}.sql`.
Local test users and invoices for every workflow step: `dev/workflow_test_data.sql` (LOCAL ONLY; it refuses a non-local server).

## Changing the schema

- **Tables**: append guarded statements to the table file's UPGRADES section, for example
  `ALTER TABLE app.vendors ADD COLUMN IF NOT EXISTS email varchar(255);`. Leave the
  `CREATE TABLE` block alone so databases created earlier still receive the change.
- **Types / functions / views**: edit the file and re-run `deploy_schema.sql`. It drops every
  `usp_*` / `ufn_*` function, `vw_*` view and `udt_*` type of every module schema and recreates them in one transaction.
- **New files** must be added to `deploy_schema.sql`, after anything they depend on. New tables also go in
  `seed/seed.sql` if they need demo data.
- Functions are not executable by `PUBLIC`. The backend connects as the database owner; if you use
  a dedicated role, grant it `USAGE ON SCHEMA app` and `EXECUTE ON ALL FUNCTIONS IN SCHEMA app`.

## Report builder v2 (schema "LATAM_V2", H-PO-PD-001)
- Deploy with `PGCLIENTENCODING=UTF8` (accents are double-encoded otherwise).
- New tables: `gpp.gpp_po_numbers`, `gpp.gpp_po_imputations`, `"LATAM_V2".report_folders` / `report_folder_shares`,
  `report_user_groups` / `report_user_group_rules`, `report_entry_options` / `report_entry_targets`; `reports.folder_id`; report kinds
  `GP_PO_LINES`, `GP_PO_IMPUTATION`. Reference data: `seed/report_reference.sql` (folders, GP groups + entries).
- `usp_report_run(..., p_page_size 0 = all rows, p_overrides jsonb)` returns the extra fields `groupings, group_headers, grand_total, options`.
- New: `usp_report_range_list`, `usp_report_folder_list/save/delete`, `usp_report_entry_list`. Changed (new trailing params, new result fields):
  `usp_report_create(+p_folder_id)`, `usp_report_update(+p_set_folder, p_folder_id)`, `usp_report_list(+p_folder_id)`.
- Run-page options like Salesforce (H-PO-PD-003): `usp_report_options(module, user, type)` returns the Date Field list, Range list, Show labels, groupable
  fields (+ date granularities) and summary fields of a kind. Ranges now include fiscal year / quarter and Next N / Current-and-Previous / N-ago variants
  (`ufn_report_range(key, n, today, week_start, fy_start)`; `usp_report_range_list(p_user_id)`). Week start follows the user's language
  (`app_auth.users.preferences.language` -> setting `week_start.<lang>`: en Sunday, es Monday; default Monday); the fiscal year start month is the setting
  `fiscal_year_start_month` (default 1 = calendar year). Settings: table `report_settings`, `usp_report_setting_list`, `usp_report_setting_save` (Admin).
  New date granularities: calendar-month, calendar-quarter, fiscal-quarter, fiscal-year, day-of-week, day-of-month. A filter with `unlocked: true` and
  no value is a run-time placeholder (skipped until a value is given). Tests: `tests/test_report_options.sql`. Converter for the 94 GP reports:
  `shared/tools/sf-report-to-def.cjs` (see `shared/handoffs/H-PD-PB-002-gp-all-reports-VS.md`).
- Definition format, run result and errors: `shared/handoffs/H-PD-PB-001-report-builder-VS.md`. Tests: `tests/test_reports.sql`, `tests/test_report_builder_v2.sql`.
