# Agent changelog — Cargill-InvoiceProcessing-Custom-App-database

What each agent changed in this repo, and why. Newest entry on top. Never delete or rewrite old entries.
Written for a future developer who has no context.

## Entry format
```markdown
## YYYY-MM-DD — <short title> (Feature: <feature-name>)
**Agent:** database-agent · **Status:** Done | Partial | Blocked · **Handoffs:** H-xx-yy-nnn

### What changed
- `path/to/file` — what changed

### Why
<the reason / the request it answers>

### Cross-repo impact
- <repo>: <what they must know or do> (handoff ID)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- None
```

---

## 2026-12-16 — Invoice list: Process filter (Feature: gp-list-filters)
**Agent:** database-agent · **Status:** Done in this project; latam_v3 pending · **Handoffs:** H-DB-V3-001 (latam_v3 owner), backend

### What changed
- `postgres/common/invoices/templates/procedures/usp_invoice_list.sql.tpl`: new last parameter `p_process_id uuid DEFAULT NULL` (NULL = every process), filter `v.process_id = p_process_id`; regenerated `gpp/`, `sjo/`, `rospbu/invoices/procedures/usp_invoice_list.sql`. Callers that don't pass it get the same result as before (signature change approved by the user).
- `postgres/tests/test_invoice_list.sql` (new): process only, with status + search, NULL = all, unknown process = no row, sjo / rospbu accept it. Passes locally with test_invoice_views and test_reports.

### Why
GP Invoices page: Process dropdown, Status dropdown and search box instead of the View filter.

### Cross-repo impact
- backend: sends `p_process_id` only when filtering; 501 `processFilter` when the database function lacks it.
- **H-DB-V3-001 (latam_v3, source not in this workspace):** `latam_v3.usp_gpp_invoice_list(p_module_id, p_search, p_status, p_page, p_page_size)` on Supabase has no process parameter. Add `p_process_id uuid DEFAULT NULL` as the LAST parameter with `AND (p_process_id IS NULL OR <invoice>.process_id = p_process_id)` (same for usp_sjo_ / usp_rospbu_invoice_list). Until then the GP Process dropdown hides itself on first use.

### New env vars / dependencies / commands for the user
- None. Deploy through the pipeline (plan shows a changed function in gpp, sjo, rospbu).

### Still to do / known issues
- H-DB-V3-001 above.

---

## 2026-12-16 — Pipeline runs ManualMigrations; targets switched to AWS RDS (Feature: deployment)
**Agent:** database-agent · **Status:** Done (tested locally; not yet run in Vela or against RDS) · **Handoffs:** backend (connection settings)

### What changed
- `Build/migrate.sh` (new): runs each `ManualMigrations/{Schema,Data}` file once per database in file-name order, in one transaction with its row in `dbproject.migration_history` (sha256, phase, applied / baselined, when, who, commit); advisory lock; an edited applied file stops the run (exit 5); empty target = baselined. `-- Phase: post-deployment` runs at the end of apply; `-- Transaction: none` for batches. `baseline <file>` for databases migrated by hand.
- `Build/deploy.sh`: new mode `migrate`; apply refuses while a pre-deployment migration is pending (exit 3), runs post-deployment migrations and runtime grants; in UAT / PROD a build that ran migrations re-plans and stops before applying.
- `Build/generate-plan.sh`, `Build/lib/dbproject.py`: pending migrations are listed in the plan / `deployment.sql` and part of the plan digest; `migrations` sub-command; report lists migrations run.
- `.vela.yml`: steps `dev-migrate` (push dev, deployment dev), `uat-migrate` / `prod-migrate` (deployments only); parameter `run_migrations`; RDS setup notes in the header.
- AWS RDS: `Docker/Dockerfile` bakes in the RDS CA bundle (`/etc/ssl/certs/rds-global-bundle.pem`); `config/environments/{dev,uat,prod}.env` use `DB_SSLMODE=verify-full` + `DB_SSLROOTCERT`; `Build/common.sh` passes `PGSSLROOTCERT` and checks it.
- `Build/grants.sh` (new): after every apply, `APP_RUNTIME_ROLE` (per environment, empty = off) gets schema USAGE, table DML, sequences and EXECUTE (all functions are SECURITY INVOKER). pgschema ignores that role's grants (generated `.pgschemaignore` `[privileges]`), so plans don't revoke them and verify sees no drift.
- Security fix: `postgres/predeploy/00_schemas.sql` adds `ALTER DEFAULT PRIVILEGES REVOKE EXECUTE ON FUNCTIONS FROM PUBLIC` - the per-schema lines never removed PUBLIC's EXECUTE (a bootstrapped database had all 137 functions executable by PUBLIC). `ManualMigrations/Schema/2026-12-16_revoke_public_execute.sql` revokes it on existing databases.
- Tests: `tests/deploy/scenarios.sh` 19 (migrations once / in order / rollback / edited file), 20 (UAT / PROD approval flow), 21 (runtime grants, no drift); 01 checks baselining and no PUBLIC EXECUTE. 21 of 21 pass (`bash tests/deploy/run-local.sh`).
- Docs: `docs/DEPLOYMENT.md` (RDS section: endpoint, network, TLS, roles, first deployment, snapshots), `ManualMigrations/README.md`, `README.md`, `CLAUDE.md`.

### Why
User requests: "update vela file in database project to run in db migration on DB Project" and "We are going to deploy this DB on AWS RDS, Update vela accordingly."

### Cross-repo impact
- backend: on RDS connect as the runtime role (not the deployment role) with `DB_SSL=verify-full` and `DB_SSL_CA` = the RDS CA bundle (settings only, no code change).

### New env vars / dependencies / commands for the user
- Vela: deployment parameter `run_migrations`; same 15 secrets, now RDS endpoint / deployment role. `config/environments/<env>.env`: set `APP_RUNTIME_ROLE` once the DBA has created the role.
- Rebuild and publish the tool image (contains the RDS CA bundle) and update `TOOLS_IMAGE`.

### Still to do / known issues
- Not yet run in Vela (`vela validate pipeline` not run here) or against an RDS instance: the first DEV run must confirm TLS verify-full and network access from the workers.
- Supabase DEV: the next pipeline run there would run `2026-12-16_revoke_public_execute.sql` and re-run the two older migrations (both idempotent) unless baselined.
- Data copy from Supabase to RDS is a one-time manual step (runbook).

## 2026-12-10 — Reports tab + invoice views moved to schema "LATAM_V2" (Feature: invoice-views)
**Agent:** database-agent · **Status:** Done (applied to Supabase DEV) · **Handoffs:** None

### What changed
- `postgres/common/reports/` and `postgres/common/invoice_views/` -> `postgres/latam_v2/{reports,invoice_views}/`; every object is now `"LATAM_V2".<name>` (quoted: upper case): tables reports, report_views, report_subscriptions, invoice_views; 5 result types; 20 functions. `objects.sql`, `seed.sql`, `tests/test_reports.sql`, `tests/test_invoice_views.sql` and the `auth/tables/01_users.sql` header follow.
- `postgres/predeploy/00_schemas.sql` — `CREATE SCHEMA IF NOT EXISTS "LATAM_V2"` + default privileges; `config/project.conf` — `MANAGED_SCHEMAS` gets `LATAM_V2` (last).
- `.pgschemaignore` (new, repository root) — the 30 tables of the other data model that already live in "LATAM_V2" on Supabase (gp_invoice, app_user, picklist_master, ...) are excluded from pgschema, so plans never drop or change them.
- `Build/lib/dbproject.py` — the dependency check also reads quoted schema references (`"LATAM_V2".reports`).
- `ManualMigrations/Schema/2026-12-10_move_reports_to_LATAM_V2.sql` (new, listed in its README) — drops the old report functions / types in app and moves the 3 report tables with `ALTER TABLE ... SET SCHEMA` (rows, indexes, constraints kept).
- `tests/deploy/scenarios.sh` — table counts: 42 in the five other schemas, 4 in "LATAM_V2".
- Supabase DEV (2026-12-10, one transaction): the manual migration, `app_auth.users.preferences` + `ck_users_preferences`, the "LATAM_V2" types, `"LATAM_V2".invoice_views`, the 20 "LATAM_V2" functions and the 2 preference procedures, EXECUTE revoked from PUBLIC. Dry-run first on PGlite from the pre-move state: rows kept, a stand-in table of the other model untouched, every SQL test green.

### Why
User request: "shift all tables of reports and view to LATAM_v2 on supabase". Decisions: the existing upper-case schema "LATAM_V2" on Supabase (not a new lower-case one); tables, types and functions all move; existing rows move and nothing is left in app.
Before the move "LATAM_V2" held 30 tables, no functions, no grants for anon / authenticated / service_role and no default privileges, so the moved tables are not exposed to the Supabase API (same as app).

### Cross-repo impact
- backend: calls `LATAM_V2.usp_*` (quoted by `functionCall`); must be deployed with this change, the old `app.usp_report_*` functions are gone.

### New env vars / dependencies / commands for the user
- None. Other environments: run the manual migration before the deployment that manages "LATAM_V2".

### Still to do / known issues
- The pipeline path (`Build/validate-schema.sh` / `deploy.sh plan`) with the upper-case schema and `.pgschemaignore` is not run yet (needs the tool image and a build database); the first plan must show no destructive change for "LATAM_V2". pgschema 2.x replaces `.pgschemaignore` by `pgschema.toml` [ignore].
- Index prefix `uq_` still undecided (`uq_` vs `ux_`).

## 2026-12-10 — Invoice list views + user preferences (Feature: invoice-views)
**Agent:** database-agent · **Status:** Done (not deployed to Supabase) · **Handoffs:** None

### What changed
- `common/invoice_views/tables/50_invoice_views.sql` — new table `app.invoice_views` (module, name, is_public, definition jsonb, creator); unique name per owner and module (`uq_invoice_views_owner_name`).
- `common/invoice_views/types/udt_invoice_view_result.sql`, `functions/ufn_invoice_view_default.sql` (built-in "All Invoices" per app: SJO columns for sjo, the usual GP columns otherwise), `ufn_invoice_view_row.sql`, `ufn_invoice_view_check.sql` (name rules, no grouping, invoice_code forced first, definition validated by `ufn_report_build`).
- `common/invoice_views/procedures/usp_invoice_view_list|create|update|delete|run.sql` — list (built-in first, own, public of others), creator-only update / delete (delete also clears the view from every user's preferences), run = one page through the report engine (`usp_report_run`, type INVOICES) with search, sort override and paging (≤200).
- `common/reports/functions/ufn_report_build.sql` — new definition key `search` (≤200 chars): invoice_code or any shown text column contains the text (ILIKE, LIKE characters escaped).
- `auth/tables/01_users.sql` — new column `preferences jsonb NOT NULL DEFAULT '{}'` + `ck_users_preferences` (object): `{ language: en|es, defaultViews: { <app module slug>: viewId } }`.
- `auth/types/udt_user_preferences_result.sql`, `auth/procedures/usp_user_preferences_get.sql`, `usp_user_preferences_update.sql` (merge; unknown key / module, bad language or id → CA400; null forgets a module's view).
- `objects.sql` — the new objects; `seed.sql` — 4 demo views (GP public + private, sjo, rospbu).
- `tests/test_invoice_views.sql` — new; passes on PGlite with `test_reports.sql` and every other test.

### Why
User request: "On Invoice List page, 1. instead of Status filter, add View filter where user can create own view based on own preferences. 2. View contains columns selection and filter conditions 3. User table should have column default_view storing last selected view, along with preferred_language storing language selected for localization". The user chose one preferences JSON column in the users table (instead of two columns), private or public views, and all three apps.
A view is a saved report definition of type INVOICES without grouping, so any catalog field can be a column or a filter. `defaultViews` is keyed by the app module slug (the URL `:appId`), not the application code, because views belong to a module and GP has several modules.

### Cross-repo impact
- backend: new functions called by `/api/apps/:appId/invoice-views` and `/api/auth/me/preferences`.

### New env vars / dependencies / commands for the user
- Supabase deploy needed (approval required): new table, new `app_auth.users.preferences` column, new types / functions, updated `ufn_report_build`.

### Still to do / known issues
- Index prefix `uq_` used again; the `uq_` vs `ux_` naming is still undecided.

## 2026-12-08 — Report builder deployed to Supabase by hand (Feature: reports)
**Agent:** database-agent · **Status:** Done (user-approved one-off apply, one transaction) · **Handoffs:** none

### What changed
- Supabase (`app` schema), from the repo files of the "Report builder objects" entry: `app.reports` + `report_type` (default INVOICES, `ck_reports_type`) and `definition jsonb` (table had 0 rows); dropped the old `usp_report_create(uuid, uuid, text, text, boolean, text)`, `usp_report_list / _get / _subscribe`, `ufn_report_row` and the types `udt_report_result` / `udt_report_list_result` (no CASCADE), then created the 4 types and 12 functions of the new version; EXECUTE revoked from PUBLIC on all 12.
- Dry run first on PGlite: old Reports deploy → this migration → seed → `tests/test_reports.sql`: passed.

### Why
User approved ("Yes, redeploy") after the report builder change.

### Cross-repo impact
- backend: the report builder API can now run against Supabase (deploy the backend build that has it).

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- Verified read-only after the apply: field list and a run per module and type (gpp / sjo / rospbu) work. `app.invoice_audit_log` is empty on Supabase, so Invoice History reports show no rows until invoices are edited.
- `status_code` is still on `app.reports` (legacy, unused); dropping it needs approval.

---

## 2026-12-08 — Report builder objects (Feature: reports)
**Agent:** database-agent · **Status:** Done (PGlite: `tests/test_reports.sql` passes; deployed to Supabase 2026-12-08, see the next entry) · **Handoffs:** none (backend + frontend in the same change)

### What changed
- `common/reports/tables/47_reports.sql` — `report_type` (INVOICES | INVOICE_HISTORY, check `ck_reports_type`) and `definition jsonb`. `status_code` is kept but legacy (no longer written); dropping it needs approval.
- Types: `udt_report_result` / `udt_report_list_result` changed (report_type, definition; status_* removed); new `udt_report_field_result`, `udt_report_run_result`.
- New `ufn_report_catalog` (fields per report type: history data, shared invoice fields from `vw_invoice_summary`, app table columns), `ufn_report_condition` (operator → SQL, values as literals only), `ufn_report_build` (validates a definition and builds the query; identifiers only from the catalog).
- `usp_report_create` — new signature `(p_module_id, p_user_id, p_name, p_description, p_is_public, p_report_type, p_definition)`; old one with `p_status_code` is replaced. New `usp_report_update`, `usp_report_delete` (creator only, CA409), `usp_report_field_list`, `usp_report_run` (page, groups ≤ 1000).
- `objects.sql`, `seed.sql` (9 demo reports with definitions), `tests/test_reports.sql` (rewritten: definitions, injection, grouping, history, update / delete).

### Why
User request: Salesforce-style report builder with report types, any-field filters, grouping and column choice.

### Cross-repo impact
- backend: new / changed function signatures (same change).

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- Index naming `uq_` was used for the reports unique keys; `uq_` vs `ux_` is still undecided.

---

## 2026-12-08 — Reports deployed to Supabase by hand (Feature: reports)
**Agent:** database-agent · **Status:** Done (user-approved one-off apply) · **Handoffs:** none

### What changed (database, not files)
- Supabase (db `postgres`, PostgreSQL 17.11): applied `app.reports`, `app.report_views`, `app.report_subscriptions` (+ indexes),
  `app.udt_report_result`, `app.udt_report_list_result`, `app.ufn_report_row` and `app.usp_report_list|get|create|subscribe` in ONE transaction,
  definitions generated from the repo files (types guarded, EXECUTE revoked from PUBLIC). No seed data.
- Rehearsed first on PGlite: base schema without the reports objects, apply, re-apply (idempotent), seed, `tests/test_reports.sql`.
- Before: read-only check (dependencies `app.app_modules`, `app.statuses(code)`, `app_auth.users`, `app.ufn_like_contains` present; no report objects).
- After: `tests/test_reports.sql` passed on Supabase inside a rolled-back transaction; verify: all objects present, 0 functions executable by PUBLIC,
  0 report rows, invoice / user / module counts unchanged (77 / 54 / 36, 15 users, 9 modules).

### Why
User asked to deploy the Reports feature to Supabase (the Vela pipeline still cannot run).

### Still to do / known issues
- The first pipeline run must plan no change for these objects (drift check).
- The API needs the new backend build (`common/reports`) before the Reports tab works; the deployed backend / Docker images are not rebuilt yet.
- Rollback (if ever needed): drop the 5 functions, the 2 types and the 3 tables (reports, views and subscriptions are lost).

---

## 2026-12-08 — Reports tables and procedures (Feature: reports)
**Agent:** database-agent · **Status:** Done (PGlite: `tests/test_reports.sql` passes; deployed to Supabase the same day, see the entry above) · **Handoffs:** none

### What changed
- `common/reports/tables/47_reports.sql`, `48_report_views.sql`, `49_report_subscriptions.sql` (new) — reports per app module (name unique per module, case-insensitive),
  last view per user, subscriptions.
- `common/reports/types/udt_report_result.sql`, `udt_report_list_result.sql`; `functions/ufn_report_row.sql`;
  `procedures/usp_report_list.sql` (ownership ALL|MINE|PUBLIC, type ALL|RECENTLY_VIEWED|RECENTLY_CREATED|SUBSCRIBED, 30-day window), `usp_report_get.sql` (upserts the view),
  `usp_report_create.sql` (CA400 / CA404 / CA409), `usp_report_subscribe.sql`.
- `objects.sql` — the new objects; `seed.sql` — 8 demo reports; `tests/test_reports.sql` (new).

### Why
Reports tab of every app (list, filters, details, subscribe).

### Cross-repo impact
- backend `common/reports` calls these procedures.

### Still to do / known issues
- Index names use `uq_` like the existing tables; the `uq_` vs `ux_` convention is still open.

---

## 2026-11-24 — Invoice Audit History deployed to Supabase by hand (Feature: invoice-audit-history)
**Agent:** database-agent · **Status:** Done (user-approved one-off apply) · **Handoffs:** none

### What changed (database, not files)
- Supabase (session pooler, db `postgres`, PostgreSQL 17.11): applied `app.invoice_audit_log` (+ index), `app.udt_invoice_audit_result`,
  `app.ufn_invoice_audit_label`, `app.ufn_invoice_audit_trigger`, `gpp|sjo|rospbu.usp_invoice_audit_list` and the three
  `trg_<app>_invoices_audit` triggers, in ONE transaction, definitions generated from the repo files (types guarded, EXECUTE revoked
  from PUBLIC). Rehearsed first on a disposable PostgreSQL (apply on a DB without the objects, re-apply, tests).
- Before: read-only check (schemas, dependencies, needed columns on the 3 invoice tables, no audit objects present).
- After: `tests/test_invoice_audit.sql` passed on Supabase inside a rolled-back transaction; verify: all objects present,
  0 audit rows, invoice row counts unchanged (77 / 54 / 36).

### Why
The Vela pipeline cannot run yet (TOOLS_IMAGE placeholder, no `dev` branch, no Docker on the dev machine); the user asked to deploy now.

### Still to do / known issues
- The first pipeline run must plan no change for these objects (drift check); if pgschema plans differently, review before applying.
- History starts now: existing invoices have no "Created" event. Until the new backend is deployed, API changes are attributed to
  `updated_by` when it changes, otherwise "System".
- Rollback (if ever needed): drop the 3 triggers, the 5 functions, the type and the table (the history is lost).

---

## 2026-11-24 — Invoice Audit History: audit table + trigger + list function (Feature: invoice-audit-history)
**Agent:** database-agent · **Status:** Done (structure build + SQL tests on a disposable PostgreSQL 17 / PGlite; not deployed) · **Handoffs:** none

### What changed
- `postgres/common/invoices/tables/46_invoice_audit_log.sql` (new) — `app.invoice_audit_log`: one row per create / update / delete
  of an app invoice row (`app_schema`, `invoice_id`, `invoice_code`, `action`, `changes` jsonb, `actor_user_id`, `created_at`,
  `event_seq` for ordering). No FK to the invoice (history outlives a delete).
- `postgres/common/invoices/functions/ufn_invoice_audit_trigger.sql` (new) — AFTER INSERT/UPDATE/DELETE row trigger function:
  changed columns only (updated_at/updated_by/created_at/created_by ignored; an update changing nothing else writes no row).
  Actor = session setting `app.user_id` (set by the API per call), else created_by / a changed updated_by, else NULL = system.
- `postgres/common/invoices/functions/ufn_invoice_audit_label.sql` (new) — reference ids stored as names (process, cities, team,
  assigned user, vendor, station, module, country, BU, ERP) at the time of the change.
- `postgres/common/invoices/templates/triggers/trg_{{T}}_audit.sql.tpl` (new) -> `<app>/invoices/triggers/trg_<app>_invoices_audit.sql`.
- `postgres/common/invoices/templates/procedures/usp_invoice_audit_list.sql.tpl` (new) -> `<app>.usp_invoice_audit_list(p_invoice_code)`
  returning `app.udt_invoice_audit_result` (new type) newest first; CA404 for an unknown invoice.
- `postgres/objects.sql` — the new files (table, type, functions, procedures, a new "Triggers" section at the end).
- `postgres/tests/test_invoice_audit.sql` (new) — created / updated / actor / names / no-op update / system / list / CA404 / deleted.

### Why
Invoice Details gets an "Audit History" tab (actions on the invoice with date/time, user and field changes). A trigger catches
every write path (UI, bulk create, SAP / OnBase sync, mailbox) without changing any usp_* signature.

### Checks
`Build/lib/dbproject.py build` ok (297 objects, 3 triggers); predeploy + schema + postdeploy + seed + all 4 SQL test files pass on
PGlite (PostgreSQL 17 in-process; Docker was not available, so `tests/deploy/run-local.sh` and the pgschema plan were not run).

### Still to do / known issues
- Run `bash tests/deploy/run-local.sh` / the pipeline plan once (first trigger in the project: check pgschema plans it as expected).
- History starts at deployment; existing invoices have no "Created" event. CCPP rows, attachments and line items are not audited.
- `Artifacts/` not regenerated here (the build does it).

---

## 2026-11-16 — DACPAC-style database project: build, pgschema plans, Vela pipeline (Feature: database-devops)
**Agent:** database-agent · **Status:** Done locally (no real environment deployed) · **Handoffs:** none

### What changed
- `docs/ASSESSMENT.md` — phase-1 assessment (inventory, verified tool behaviour, risks).
- Table files folded declaratively: every UPGRADES section merged into its `CREATE TABLE` (verified: a build of the new
  files and of the old files are identical for pgschema in all 5 schemas). Reference rows moved to
  `postgres/postdeploy/{10_applications_db_schema,20_statuses,30_master_data_entities}.sql`; schemas / default privileges
  to `postgres/predeploy/00_schemas.sql`; `postgres/objects.sql` = ordered object manifest.
- `postgres/deploy_schema.sql` — now local bootstrap only (predeploy + objects.sql + postdeploy).
- `common/shared/migrations/ids_to_uuid.sql` moved to `ManualMigrations/Schema/2026-11-12_ids_to_uuid.sql`.
- `postgres/seed_master_data.sql` — fixed: updated the removed `app.invoices`; now updates each app's invoice table
  (fresh docker databases failed to seed before).
- New: `Build/{common,build-schema,validate-schema,generate-plan,deploy,verify}.sh`, `Build/lib/dbproject.py`,
  `config/project.conf`, `config/environments/{dev,uat,prod,local}.env`, `Docker/Dockerfile`, `.vela.yml`, `.sqlfluff`,
  `.gitattributes`, `.gitignore`, `.dockerignore`, `tests/deploy/{scenarios,run-local}.sh`, `docs/DEPLOYMENT.md`,
  `ManualMigrations/README.md`; README / CLAUDE.md / DECISIONS (D-DB-004) updated.

### Why
User request: source-controlled PostgreSQL project with build, validation, schema comparison, generated deployment
SQL + JSON plan, DEV/UAT/PROD deployments through Vela, open-source tools only.

### Cross-repo impact
- backend: `docker-compose.yml` still mounts `postgres/` and runs `deploy_schema.sql` + `seed.sql` (still works).
  No object definitions changed.

### New env vars / dependencies / commands for the user
- Vela repo secrets `{dev,uat,prod}_db_{host,port,name,user,password}`; tool image to publish (replace `TOOLS_IMAGE`).
- `bash tests/deploy/run-local.sh` (Docker) runs the deployment scenario tests.

### Still to do / known issues
- Not run in Vela or against Supabase yet (no access): first DEV run must be watched. `dev` / `uat` branches do not exist yet.

---

## 2026-11-16 — Mailbox settings + Inbox objects converted from integer ids to uuid (Feature: email-configuration + email-inbox)
**Agent:** database-agent · **Status:** Done (not deployed; nothing executed against any DB) · **Handoffs:** none (contract in parent `DECISIONS.md` D-024, D-025)

### What changed
Every id / `*_id` type column, parameter and local variable became `uuid`. Counts and paging (`attachment_count`,
`total_items`, `total_pages`, `page`, `page_size`, `p_page`, `p_page_size`, `v_rows`) stay `integer`. Function names,
parameter names and order, defaults, behaviour, error codes and messages are unchanged.
- `postgres/types/response/udt_mailbox_detail_result.sql`, `udt_mailbox_list_result.sql` — `id`, `module_id` → uuid.
- `postgres/types/response/udt_mailbox_email_list_result.sql`, `udt_mailbox_email_detail_result.sql` — `id`, `mailbox_id`,
  `invoice_id` → uuid.
- `postgres/types/response/udt_mailbox_option_result.sql` — `id` → uuid.
- `postgres/functions/ufn_mailbox_row.sql` — `ufn_mailbox_row(p_mailbox_id uuid)`.
- `postgres/procedures/mailbox/usp_mailbox_save.sql` — `p_mailbox_id uuid`; locals `v_id`, `v_module_id`,
  `v_current_module_id` uuid. Create still takes the new id from `INSERT … RETURNING id` (table default `gen_random_uuid()`).
- `usp_mailbox_delete(p_mailbox_id uuid)`, `usp_mailbox_get_by_id(p_mailbox_id uuid)`.
- `usp_mailbox_email_list(p_application_code text, p_status text DEFAULT NULL, p_mailbox_id uuid DEFAULT NULL,
  p_search text DEFAULT NULL, p_page integer DEFAULT 1, p_page_size integer DEFAULT 10)`.
- `usp_mailbox_email_get_by_id(p_application_code text, p_email_id uuid)`.
- `usp_mailbox_email_set_status(p_application_code text, p_email_id uuid, p_status text, p_note text DEFAULT NULL)`;
  local `v_invoice_id` uuid.
- `usp_mailbox_attachment_list(p_email_id uuid)`, `usp_mailbox_attachment_get_by_id(p_attachment_id uuid)`.
- `usp_mailbox_list` and `usp_mailbox_list_for_application` — no text change needed (no id parameters); they return the
  converted types. `common/apps/procedures/usp_app_module_list.sql` — checked, no change (already returns uuid ids).
- `postgres/tests/test_mailboxes.sql`, `postgres/tests/test_mailbox_emails.sql` — ids read from `t_ctx` with `::uuid`;
  unknown ids use `'00000000-0000-0000-0000-000000000000'::uuid` instead of `-1`; test `invoice_id` values 123 / 77 became
  fixed uuids `…000000000123` / `…000000000077`. Order assertions that relied on increasing integer ids were rewritten:
  the e3 / e4 received_at tie (list order `received_at DESC, id DESC`) now computes the expected pair order at setup from
  the two uuids (`t_ctx 'tie34'`), and the attachment list checks the file set by name plus "returned order = order by id".
- `postgres/deploy_schema.sql` — no change (same file names; its DROP loop removes the old integer overloads on a full run).

### Why
Ashish Shende's "GUID changes" commit (0e25c59, merged locally in b9a4560) converted all tables, types and functions to uuid
ids (D-024). These mailbox / Inbox files were written before that merge and still used integer ids, so they no longer matched
`app.mailboxes`, `app.mailbox_emails`, `app.mailbox_email_attachments` and `app.app_modules`. D-025 approved the conversion.

### Cross-repo impact
- Backend and frontend convert their side at the same time (D-025): ids are strings (uuid) in the API.
- Supabase: `CREATE OR REPLACE` with a new parameter type creates an overload, so the old integer-signature functions
  must be dropped there first (and the changed types recreated). The main session builds that paste-ready script (D-019).

### New env vars / dependencies / commands for the user
- None in this repo. Supabase script: see Cross-repo impact.

### Still to do / known issues
- Not executed anywhere (no local DB). Tests not run.
- "ordered by id" (attachment list, tie-breakers in `usp_mailbox_list`, `usp_mailbox_email_list`,
  `usp_mailbox_list_for_application`, and `a.id` in `usp_app_module_list`) is still deterministic but no longer means
  insertion order. Left unchanged on purpose (no behaviour change in this task).

## 2026-11-05 — Inbox functions: received emails per application (Feature: email-inbox)
**Agent:** database-agent · **Status:** Done (not deployed; nothing executed against any DB) · **Handoffs:** none (contract fixed in parent `DECISIONS.md` D-023)

### What changed
- `postgres/types/response/udt_mailbox_email_list_result.sql` — new type: `id, mailbox_id, mailbox_address, module_slug,
  module_name, from_name, from_address, subject, received_at, attachment_count integer, status, status_note, invoice_id,
  total_items, total_pages, page, page_size`.
- `postgres/types/response/udt_mailbox_email_detail_result.sql` — new type: `id, mailbox_id, mailbox_address, module_slug,
  module_name, from_name, from_address, to_addresses, cc_addresses, subject, body_text, received_at, attachment_count,
  status, status_note, invoice_id, created_at, updated_at`.
- `postgres/types/response/udt_mailbox_option_result.sql` — new type: `id, address, folder, module_slug, module_name`.
- `postgres/procedures/mailbox/usp_mailbox_email_list.sql` — `app.usp_mailbox_email_list(p_application_code text,
  p_status text DEFAULT NULL, p_mailbox_id integer DEFAULT NULL, p_search text DEFAULT NULL, p_page integer DEFAULT 1,
  p_page_size integer DEFAULT 10) RETURNS SETOF app.udt_mailbox_email_list_result`. Scope: mailbox → module → application
  with `code = p_application_code` (exact match, same as other functions using `applications.code`). Search subject / from name /
  from address via `ufn_like_contains`. Order `received_at DESC, id DESC`. Page clamped. `attachment_count` = non-inline
  attachments. CA400 'PageSize must be between 1 and 100.' and 'Status must be New, Processed, Ignored or Failed.'
- `postgres/procedures/mailbox/usp_mailbox_email_get_by_id.sql` — `app.usp_mailbox_email_get_by_id(p_application_code text,
  p_email_id integer) RETURNS SETOF app.udt_mailbox_email_detail_result`; no row when not found or another application.
- `postgres/procedures/mailbox/usp_mailbox_email_set_status.sql` — `app.usp_mailbox_email_set_status(p_application_code text,
  p_email_id integer, p_status text, p_note text DEFAULT NULL) RETURNS app.udt_mailbox_email_detail_result`.
  New→Ignored, Failed→Ignored, Ignored→New; same status = no-op (note not changed either) that returns the row.
  CA400 'Status must be New or Ignored.' / 'Note must be at most 1000 characters.' (after trim);
  CA404 'Email not found.' (also another application); CA409 'This email is linked to an invoice and can''t be changed.'
  (status Processed or invoice_id set — checked before the no-op) and 'A failed email can only be ignored.' (Failed→New).
  Note: Ignored = given note or keep current; New = given note or NULL; blank note = not given. Row locked `FOR UPDATE OF e`;
  `updated_at = now()` on a change. Returns the row through `usp_mailbox_email_get_by_id`.
- `postgres/procedures/mailbox/usp_mailbox_attachment_list.sql` — `app.usp_mailbox_attachment_list(p_email_id integer)
  RETURNS SETOF app.udt_mailbox_attachment_result` (existing type, unchanged): non-inline only, ordered by id.
- `postgres/procedures/mailbox/usp_mailbox_attachment_get_by_id.sql` — `app.usp_mailbox_attachment_get_by_id(p_attachment_id integer)
  RETURNS SETOF app.udt_mailbox_attachment_result`; no row when not found (inline attachments are returned too).
- `postgres/procedures/mailbox/usp_mailbox_list_for_application.sql` — `app.usp_mailbox_list_for_application(p_application_code text)
  RETURNS SETOF app.udt_mailbox_option_result`: active and inactive mailboxes of the application, ordered
  `lower(address), lower(folder), id`.
- `postgres/deploy_schema.sql` — `\ir` lines only: the three types after `udt_mailbox_list_result`; the six functions after
  `usp_mailbox_delete`. The drop loop already drops every `app.usp_*` / `app.udt_*`, so they are recreated on each run.
- `postgres/tests/test_mailbox_emails.sql` — new test (BEGIN … ROLLBACK; own applications `ZZINB` / `ZZINB2`, modules,
  mailboxes; emails via `usp_mailbox_email_upsert`, attachments via `usp_mailbox_attachment_add`): scope per application
  (list / get / set_status CA404), status filter + CA400, mailbox filter, search (incl. literal `%` / `_`), order incl. same
  `received_at` tie-break, paging + clamping + page size CA400, row content, `attachment_count` ignores inline, detail,
  every allowed / refused status change with exact CA409 messages, note rules, attachment list / get, mailbox options.

### Why
The application Inbox (parent `DECISIONS.md` D-020, D-021, D-023) lists received emails per application, shows one email
with its PDFs, and lets users Ignore / restore an email. No table change: every column already exists in
`tables/30_mailbox_emails.sql` and `31_mailbox_email_attachments.sql`. New result types are used so the poller's
`udt_mailbox_email_result` and the mailbox settings types stay unchanged.

### Cross-repo impact
- backend: the functions and types above are the DB → BE contract for `/api/apps/:appId/mailbox-emails`,
  `/api/apps/:appId/mailboxes` and `/api/files/mailbox-attachments/{id}` (D-023). `p_application_code` is
  `app.applications.code` as resolved by `requireAppAccess` (exact match). The attachment functions are not scoped to an
  application: the backend must check the email with `usp_mailbox_email_get_by_id` first.
- No existing `usp_*` / `udt_*` signature changed; poller and mailbox settings functions untouched.

### New env vars / dependencies / commands for the user
- None new. Deploy to Supabase via the paste-ready SQL the main session prepares (D-019): the 3 types, then the 6 functions,
  then optionally the test (without `\set` / `\echo`; it rolls back).

### Still to do / known issues
- Not executed against any database: only static checks (all 196 `\ir` paths exist, files re-read, no non-ASCII).
  The test is the first real check.
- New files use LF line endings; most existing files use CRLF (no effect on PostgreSQL).

## 2026-11-04 — Mailbox settings functions and app module list (Feature: email-configuration)
**Agent:** database-agent · **Status:** Done (not deployed; not run against any DB) · **Handoffs:** H-BE-DB-001, H-BE-DB-002, H-DB-USR-002

### What changed
- `postgres/types/response/udt_mailbox_detail_result.sql` — new type: `id, address, folder, module_id, module_slug,
  module_name, is_active, last_polled_at, last_error, created_at, updated_at` (no `delta_link`).
- `postgres/types/response/udt_mailbox_list_result.sql` — new type: the same 11 columns + `total_items, total_pages, page, page_size`.
- `postgres/functions/ufn_mailbox_row.sql` — new helper `app.ufn_mailbox_row(p_mailbox_id integer) RETURNS app.udt_mailbox_detail_result`
  (joins `app.app_modules` for slug / name; NULL when not found). Single place the row shape is built.
- `postgres/procedures/mailbox/usp_mailbox_list.sql` — `app.usp_mailbox_list(p_search text DEFAULT NULL, p_page integer DEFAULT 1,
  p_page_size integer DEFAULT 10) RETURNS SETOF app.udt_mailbox_list_result`; search address / folder / module name via
  `ufn_like_contains`; order `lower(address), lower(folder), id`; CA400 page size outside 1-100. Same pattern as `usp_sync_job_list`.
- `postgres/procedures/mailbox/usp_mailbox_get_by_id.sql` — `app.usp_mailbox_get_by_id(p_mailbox_id integer)
  RETURNS SETOF app.udt_mailbox_detail_result` (no row = not found).
- `postgres/procedures/mailbox/usp_mailbox_save.sql` — `app.usp_mailbox_save(p_mailbox_id integer, p_address text,
  p_folder text DEFAULT 'inbox', p_module_slug text DEFAULT NULL, p_is_active boolean DEFAULT true) RETURNS app.udt_mailbox_detail_result`.
  NULL id = create. CA400 required / length / email format / missing, unknown or inactive module; CA404 unknown id;
  CA409 duplicate address + folder (case-insensitive, incl. unique_violation race). On update the current module is accepted
  even when inactive (D-016). An address or folder change (exact comparison) clears `delta_link`, `last_polled_at`, `last_error` (D-017).
  Row locked FOR UPDATE on update; `updated_at = now()`.
- `postgres/procedures/mailbox/usp_mailbox_delete.sql` — `app.usp_mailbox_delete(p_mailbox_id integer) RETURNS app.udt_row_count_result`.
  CA404 not found; CA409 "This mailbox has received emails and can't be deleted. Set it to Inactive instead." (D-013);
  FOR UPDATE lock + `foreign_key_violation` fallback to the same CA409.
- `postgres/common/apps/procedures/usp_app_module_list.sql` — `app.usp_app_module_list() RETURNS SETOF app.udt_app_module_result`
  (existing type): active modules of active applications, `ORDER BY a.id, lower(m.name), m.id` (D-015).
- `postgres/deploy_schema.sql` — `\ir` lines only: the two types after `udt_mailbox_email_result`; `ufn_mailbox_row` after
  `ufn_external_ref_count` (helper functions); the four procedures after `usp_mailbox_set_cursor`; `usp_app_module_list` after
  `usp_app_module_get_by_slug`. The existing drop loop already drops every `app.usp_*`, `app.ufn_*` and `app.udt_*` composite type,
  so the new objects are recreated on each run like the others.
- `postgres/tests/test_mailboxes.sql` — new test (BEGIN … ROLLBACK, own test application `ZZMBX` + modules, no seed needed):
  module list, create + get, validation, inactive module on create, duplicates, not found, list search / order / paging,
  D-016 (keep current inactive module; switching to another inactive module → CA400), D-017 (address / folder change clears
  poll status; is_active-only and module-only changes keep it), delete rules.

### Why
Settings > Email Configuration > Email Registration needs list / save / delete for `app.mailboxes` (H-FE-BE-001 → H-BE-DB-001),
and the "Target application" dropdown needs a module list (D-014, D-015 → H-BE-DB-002). Decisions: parent `DECISIONS.md`
D-012, D-013, D-015, D-016, D-017, D-018a/b/e/f/g. A new result type is used so `udt_mailbox_result` (poller) stays unchanged.
No table change: every column already exists in `tables/29_mailboxes.sql`. No seed mailbox (D-018g).

### Cross-repo impact
- backend: new functions and types above are the contract for `/api/mailboxes` and `/api/app-modules` (H-BE-DB-001, H-BE-DB-002 responses
  list signatures and messages). The backend `moduleSlug` pre-check must allow the row's current slug on update (D-016).
- No existing `usp_*` / `udt_*` signature changed; poller functions untouched.

### New env vars / dependencies / commands for the user
- None new. Run (user, H-DB-USR-002): local `deploy_schema.sql` twice, `tests/test_integrations.sql`, `tests/test_mailboxes.sql`;
  then `deploy_schema.sql` on Supabase (can be combined with H-DB-USR-001).

### Still to do / known issues
- Not executed against any database by the agent: only static checks (every `\ir` path exists, files re-read). The tests are
  the first real check.
- Address format check in the DB is a simple `x@y.z` regex; the backend does the full validation. Folder format is checked only by the backend (D-018e).
- Mailbox files still sit outside the module layout (D-018a; moving them to `common/mailbox/` is a later task).

## 2026-11-04 — Baseline: state before agents (Feature: baseline)
**Agent:** setup (from repo analysis) · **Status:** Done · **Handoffs:** H-BE-DB-001, H-DB-USR-001

### What exists (9 commits on main, 2026-10-23 → 2026-11-04)
- Foundation: schemas `app`, `app_auth`; users, apps, modules, master data, lookups, teams (`Initial Code Commit`)
- Integrations: SAP, OnBase, S3 storage columns on attachments (`SAP integration`, `Onbase Integration`, `S3 Integration`)
- Invoices: source email for PDF; GPP legacy Salesforce fields + CCPP table; SJO fields
- Per-app schema split: `gpp`, `sjo`, `rospbu` with generated invoice SQL from templates (`app soecific schema`)
- Mailbox inbox: `app.mailboxes`, `mailbox_emails`, `mailbox_email_attachments` + types and procedures (af60749)

### Why
Recorded as the starting point so later entries have context. Reasons per commit: needs confirmation from the user.

### Cross-repo impact
- backend: calls the `usp_*` functions listed in the backend report.

### Still to do / known issues
- Mailbox types/functions and 4 attachment columns not deployed to Supabase as of 2026-11-03 (H-DB-USR-001).
- No list/save/delete mailbox functions known for the settings screen (H-BE-DB-001).
- GPP legacy Salesforce fields have no write path. ROSPBU has no app-specific fields.
- `app.mailbox_emails.invoice_id` has no FK (by design after the split).
- README partly outdated; `postgres/functions/` empty; stray note in `tables/31_mailbox_email_attachments.sql`.
