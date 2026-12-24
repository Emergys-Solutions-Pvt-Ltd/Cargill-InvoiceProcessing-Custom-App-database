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

## 2026-12-24 — Picklist tables brought back from LATAM_V2 into latam (Feature: picklists)
**Agent:** database-agent (PD) · **Status:** Done on LOCAL `cargill_dev` (not committed; hosted `latam` untouched) · **Handoffs:** none yet

### What changed
- `postgres/latam/tables/app_picklist_master.sql` (new) — was `LATAM_V2.picklist_master`: one row per Salesforce field with a fixed value list, per application. FK `application_id` -> `app_applications(id)` (RESTRICT), unique (application, object, field), check on `value_source_type` (`ADMIN_MANAGED_PICKLIST` | `LOOKUP_MASTER`).
- `postgres/latam/tables/app_picklist_value_master.sql` (new) — was `LATAM_V2.picklist_value_master`: the values. FK `picklist_id` -> `app_picklist_master(id)` (CASCADE), FK `application_id` -> `app_applications(id)` (RESTRICT), unique (picklist, `display_order`); `value_code` deliberately not unique (GP Invoice Type repeats 'Controlador Fiscal').
- `postgres/seed/picklist_reference.sql` (new, included by `deploy_schema.sql`) — 83 picklists + 1,373 values (GP 29/1,015, rospbu 30/201, sjo 24/157), exported from hosted `LATAM_V2`; insert-only, keyed by application code + object + field (no ids); skipped for an application that does not exist yet.
- `postgres/tests/test_picklists.sql` (new) — seed loaded, no orphans, constraints, RESTRICT/CASCADE, seed re-run adds nothing.
- `postgres/deploy_schema.sql` — two `\ir` for the tables (after `app_master_data_entities`), one for the seed (after the workflow reference seeds).
- Renames vs LATAM_V2: `app_id` -> `application_id`, `picklist_id`/`picklist_value_id` -> `id`, `SF_*` -> `sf_*`, `admin_added_flag` -> `is_admin_added`; audit columns `created_at` / `updated_at` (the hosted LATAM_V2 had none).

### Why
User request 2026-12-24 (PD chat): the picklists got lost when LATAM_V2 became latam_v3 -> latam. The picklist link to invoices is by text (object + field API name), so no invoice table changes.

### Cross-repo impact
- backend / frontend: none yet (new tables only; no `usp_*` / `udt_*` change). A picklist read API would be a separate request.

### Still to do / known issues
- Hosted `latam`: apply after the user approves the local result.
- The 12 foreign keys between the Salesforce sheet tables that LATAM_V2 had are NOT added (user decision: later, per application).
- Currency, ERP and the BU/country differences between LATAM_V2 and latam masters are not handled here.

---
## 2026-12-23 — Schema renamed to latam: the Salesforce-shaped design replaces the old latam (Feature: latam-final)
**Agent:** database-agent (PD) · **Status:** Done locally (not committed when written; hosted untouched) · **Handoffs:** H-PO-ALL-021, H-PD-PO-055

### What changed
- Local `cargill_dev`: old `latam` backed up and dropped; the working schema renamed to `latam` (`ALTER SCHEMA ... RENAME`); every function / view / type rebuilt by the new `deploy_schema.sql`; no object, default or trigger text names the old working schema; row counts and `pg_dump -s` identical to the pre-rename state.
- `postgres/latam/` now holds the Salesforce-shaped design: 84 tables (51 app tables + 30 sheet tables, 3 `*_invoice_app` companions), 236 routines, 24 views, 87 types, `seed/dummy_invoices.sql`, `tests/test_latam_app.sql`, `mapping/`, README. The 15 old app invoice tables (`gpp_invoices` ... `gpp_po_imputations`) and their audit triggers are removed; their names live on as views.
- `postgres/deploy_schema.sql` is the single entry point and creates this `latam` directly (fresh empty database: deploy twice, 0 schema diff against the renamed local one). The separate deploy script for the working schema is gone.
- Seeds: `seed/seed.sql` no longer loads the old invoice seeds; `seed/seed_<app>_invoices.sql` and `seed_*source_emails.sql` deleted (targeted removed tables).
- Retired: `tools/generate-app-invoice-sql.cjs` + `tools/templates/` (generated the removed tables); the one-shot generator of this design is archived in `shared/archive/latam-generator-retired/`.
- Not touched (obsolete, flagged): `migrations/migrate_to_latam_v3.sql`, `tests/test_latam_v3_copy.sql` and the older `tests/test_*.sql` that read the old invoice tables, `reset_schema.sql`.

### Why
User decision 2026-12-23 (PO chat): no duplicate schema, so no repeat of the latam_v3 clean-up. Layout A chosen by the user in the PD chat.

### Cross-repo impact
- backend / frontend: `DB_SCHEMA` default `latam`; names of `usp_*` / `udt_*` / views unchanged.

### Still to do / known issues
- Hosted: old-shape `latam` must be migrated (new tables + data), not renamed: separate brief.
- Old `tests/test_*.sql` need a port to the sheet tables.

---
## 2026-12-22 — latam_final: the app on Salesforce-shaped invoice tables, LOCAL (Feature: latam-final)
**Agent:** database-agent (D2) · **Status:** Done on local branch `feature/latam-final` (not committed when written; not hosted) · **Handoffs:** H-OR-DB-013, H-DB-OR-015, H-DB-BE-013

### What changed
- `postgres/tools/generate-latam-final.cjs`, `latam-final-compat.cjs`, `latam-final-patches.cjs` — generator: copies every `postgres/latam` object to `postgres/latam_final/` (schema + table names switched, 25 checked patches), writes the compatibility views and `postgres/deploy_latam_final.sql`.
- `postgres/latam_final/` — companion tables, `app_auth_users` additions, helper functions, fill triggers, generated views / functions / types, dummy seed, app test, mapping snapshots, README.
- `postgres/deploy_latam_final.sql` — new deploy entry point for schema `latam_final` only.

### Why
User decisions 2026-12-22 (O2 chat): run the app on `latam_final`, invoice data in the Salesforce sheet tables with the Excel column names, app tables kept, companion tables filled by trigger, no child tables, dummy data. See `postgres/latam_final/README.md`.
Later the same day (H-OR-DB-015, user in O2 chat): GP invoices point to `ros_cuit` (Salesforce lookup `BMCRF_CUIT__c`), as SJO / ROSPBU to their CUIT sheets: `vw_gpp_vendors`, GP vendor lookup, GP save/create/sync through it; dummy `ros_cuit` rows.
Typed sheet tables (H-OR-DB-018, user approval in O2 chat): sheet columns get Salesforce types (`shared/database mapping/generate-latam-final.py`, `alter-latam-final-types.sql` for an existing LOCAL schema); compat writes cast to the column type and raise CA400 field errors for over-long values; `APP` sf_user_id for app users; SJO unknown CUIT CA400; dummy seed loads through text staging tables. `usp_*` / `udt_*` / view columns unchanged.
Field error codes (H-OR-DB-019, user in O2 chat: "Translate them too"): every latam_final CA400 with `fieldErrors` also carries `fieldErrorCodes` {code, params} (helpers `ufn_lf_field_error_code` / `ufn_lf_field_error_detail`; patched in the 3 `usp_*_invoice_update_fields`); catalog `shared/database mapping/FIELD-ERROR-CODES.md`.

### Cross-repo impact
- backend: call schema `latam_final` locally (`DB_SCHEMA`), `usp_lookup_get_all(p_app)` optional app parameter; all other names, parameters and results unchanged (H-DB-BE-013).

### New env vars / dependencies / commands for the user
- `node postgres/tools/generate-latam-final.cjs [--check]`; deploy / seed / test commands in `postgres/latam_final/README.md` (local only).

### Still to do / known issues
- Known differences in `postgres/latam_final/README.md` (saves with no Salesforce field, one external ref per invoice, GP free-text CUIT, CCPP product/status).
- `postgres/latam` and `deploy_schema.sql` unchanged. Hosted untouched.

---

## 2026-12-18 — Rename schema `latam_v3` to `latam` (Feature: schema-rename)
**Agent:** database-agent · **Status:** Partial (repo only; local and hosted databases not changed yet) · **Handoffs:** H-PO-PD-023

### What changed
- `postgres/latam_v3/` renamed (git mv) to `postgres/latam/`; every `latam_v3` in code and current docs is now `latam`: `deploy_schema.sql` (CREATE SCHEMA, default privileges, all `\ir` paths), `reset_schema.sql`, all object files, `tools/templates/**`, `tools/generate-app-invoice-sql.cjs`, seeds, tests, `dev/`, `docs/`, `postgres/README.md`, `CLAUDE.md`, `DECISIONS.md`.
- Kept as history, name unchanged: `migrations/migrate_to_latam_v3.sql` (one header line added: it targets the old name; source schemas are dropped from 2026-12-18) and `tests/test_latam_v3_copy.sql` (tests that migration). The `latam.reload` setting inside the migration is a GUC name, not a schema: left alone. Older changelog entries are history and still say `latam_v3`.

### Why
User decision (2026-12-18): one lowercase schema `latam`. The databases keep their data: back up, `ALTER SCHEMA latam_v3 RENAME TO latam`, then redeploy this repo on top.

### How to verify
`git grep latam_v3` finds only the history files above and old changelog entries; generator `--check` exits 0; `deploy_schema.sql` twice on a scratch DB and all `tests/` pass; schema dump equals the old `latam_v3` dump apart from the schema name.

### Impact on other layers
Backend and frontend must use schema `latam` instead of `latam_v3` (H-PO-PB-021, H-PO-PF-017). Deploying this repo on a database that still has `latam_v3` creates an EMPTY `latam` next to it: rename the schema first.

## 2026-12-18 — Stale path comments after the restructure (Feature: db-folder-restructure)
**Agent:** database-agent (PD) · **Status:** Done (comments/docs only, uncommitted) · **Handoffs:** H-PO-PD-021

### What changed
- `postgres/seed/seed.sql` (1 comment), `postgres/tools/patch_users_team_standalone.sql` (9 `-- >>>` markers of inlined files), `postgres/tests/test_field_access.sql` and `test_workflow_engine.sql` (header comment), `postgres/README.md` (6 mentions), `CLAUDE.md` (2): old folder names (`common/...`, `auth/...`, `<app>/procedures/`) replaced by the `latam_v3/`, `seed/`, `tools/templates` paths. No SQL statement changed (only `--` comment lines and docs).

### Why
The restructure (5284bf4) left a few comment/doc mentions of the old folders; found by PO's grep and a second grep over the whole repo.

### Cross-repo impact
- None.

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- `tools/patch_users_team_standalone.sql` is a one-off patch from 2026-11-25 for the old schemas (`app_auth.users`, `app.teams`); it looks obsolete for latam_v3. Not deleted: PO to decide.

---

## 2026-12-18 — Restructure: postgres/ mirrors the Postgres catalog (Feature: db-folder-restructure)
**Agent:** database-agent (PD) · **Status:** Done on LOCAL (branch `restructure-latam-v3-folders`, not pushed, not applied anywhere) · **Handoffs:** H-PO-PD-016, H-PO-PD-017

### What changed
- ALL `postgres/` SQL moved with `git mv` into `postgres/latam_v3/{extensions,types,tables,views,materialized_views,functions,trigger_functions,triggers,sequences}/` (FLAT, one object per file, file name = object name), plus `seed/`, `migrations/`, `docs/`; `tests/`, `dev/`, `tools/` stay. The old folders (`auth/`, `common/`, `gpp/`, `sjo/`, `rospbu/`, `latam_v2/`, top-level `tables|types|functions|procedures`) are gone. Old -> new for every file: `shared/project-details/latam-v3/DB-PATH-MAP.csv`.
- Files that created several objects are split: 3 x `usp_attachment` (5 functions), 3 x `usp_sync_invoice_apply` (2), `report_folders` (+ the `reports.folder_id` upgrade block, which now sits in `report_folder_shares.sql`), `report_entries` (4 tables). The 2 templates are split the same way. Table numbers left the file names; the order lives in `deploy_schema.sql` (every `\ir` rewritten, same order).
- `tools/templates/<folder>/<name>.sql.tpl` (one template per generated object) -> `latam_v3/<folder>/` and `seed/`; `--check` ignores line endings. Triggers stay in their own `triggers/` folder: they must run after the functions (deploy drops the functions CASCADE, which drops the triggers).
- Docs: README, CLAUDE.md, DECISIONS.md, docker-init.sh, header comments; path mentions in comments rewritten from the map. No SQL logic changed.

### Why
User + Ashish decision (2026-12-18): the folders should look like what pgAdmin / Supabase show for schema latam_v3.

### Cross-repo impact
- backend / frontend: no code uses these paths (nothing changes in the database). `shared/tools/*-seed.py` now write to `postgres/seed/`.
- Ashish's `feature/database-devops-pgschema` must be rebased onto the new layout (see DB-PATH-MAP.csv).

### New env vars / dependencies / commands for the user
- psql commands: `seed/seed.sql` (was `seed.sql`), `migrations/migrate_to_latam_v3.sql`.

### Still to do / known issues
- Nothing applied to hosted (not needed: identical deploy).

---

## 2026-12-18 — Process filter on the invoice list (Feature: latam-v3)
**Agent:** database-agent (PD) · **Status:** Done on LOCAL scratch; hosted apply pending user go-ahead · **Handoffs:** H-PO-PD-015

### What changed
- `common/invoices/templates/procedures/usp_invoice_list.sql.tpl` + generated `{gpp,sjo,rospbu}/invoices/procedures/usp_invoice_list.sql`: new LAST parameter `p_process_id uuid DEFAULT NULL`; filter `(p_process_id IS NULL OR v.process_id = p_process_id)`
- NEW `tests/test_invoice_list_process.sql` (NULL = all, a process filters, unknown id = 0 rows, combines with status, exactly one signature per app)
- `postgres/README.md`: signature row updated

### Why
The backend sends `p_process_id` only when the user picks a Process; the function did not accept it, so the API answered 501.

### Cross-repo impact
- backend: `usp_<app>_invoice_list` takes `p_process_id` (named argument, last). Old 5-parameter signature is gone after deploy (the deploy drops every `usp_` function first, so no overload remains).

### New env vars / dependencies / commands for the user
- Re-run `deploy_schema.sql` on hosted latam_v3 (user approval).

### Still to do / known issues
- Hosted apply + `pg_proc` check (one signature per app).

---

## 2026-12-14 — LATAM_V3: one schema `latam_v3`, old schemas untouched (Feature: latam-v3)
**Agent:** database-agent (PD) · **Status:** Done on LOCAL (scratch + cargill_dev) · **Handoffs:** H-PO-PD-012, H-PD-PB-011

### What changed
- `deploy_schema.sql` builds only `latam_v3` (drop loop restricted to it, 6 one-time migrations removed); `reset_schema.sql` drops only `latam_v3`
- every object renamed from `NAME-MAP.csv` (66 tables, 192 routines, 87 types, 6 views, 9 triggers) by `shared/tools/latam_v3_convert.py`; templates + generator output regenerated (`--check` clean)
- NEW `common/invoices/tables/43_invoice_attachments.sql`: ONE table for all apps (`app_code`), no FK to the invoice tables; the per-app attachments template / files are gone; `usp_<app>_attachment_*` filter by `app_code`
- audit trigger passes the app key (`TG_ARGV[0]`) instead of `TG_TABLE_SCHEMA`; dynamic SQL (52 `EXECUTE` sites), `app_master_data_entities` rows, config-audit trigger names rewritten
- `statuses.code` / invoice `status` are varchar(60) in the CREATE blocks (the widen migration is gone)
- NEW `migrate_to_latam_v3.sql` (copy old -> new, guarded, re-runnable with `-v reload=1`), NEW `tests/test_latam_v3_copy.sql`; `shared/tools` field-access generators emit latam_v3 names
- `seed_master_data.sql`: removed the update of the legacy `app.invoices` table

### Cross-repo impact
- backend: schema / routine names only (see H-PD-PB-011); API unchanged; frontend none

### New env vars / dependencies / commands for the user
- `psql -f postgres/deploy_schema.sql` then `psql -f postgres/migrate_to_latam_v3.sql` (old schemas stay; drop them only on the user's word)

### Still to do / known issues
- no role restrictions yet (PUBLIC EXECUTE, user decision D6); old `main` suite `test_invoice_audit` counts triggers by name only and sees 6 instead of 3 while both worlds exist (test artifact)

## 2026-12-14 — ROSPBU: 14 columns (OF number, OF approvers 1-10, Benef. Alternativo, Plazo de Pago) + regenerated rules (Feature: rospbu-field-access)
**Agent:** database-agent (PD) · **Status:** Done · **Handoffs:** H-PO-PD-010, H-PD-PB-010

### What changed
- `common/invoices/templates/tables/40_{{T}}.sql.tpl` (rospbu UPGRADES; regenerated `rospbu/invoices/tables/40_rospbu_invoices.sql`) — +14 columns: of_number numeric(18,0), of_approver_1_id..10_id (-> app_auth.users), benef_alternativo, benef_alternativo_name, payment_term numeric(18,0)
- `common/invoices/functions/ufn_invoice_audit_label.sql` — OF approver columns show the user name
- `rospbu/procedures/usp_invoice_update_fields.sql` — whitelist +14; `rospbu/types|functions` details type / function +14 keys (45)
- regenerated `field_access_reference_rospbu.sql` (304 rules) and `field_access_visibility_rospbu.sql` (catalog 90); tests updated

### Why
User decision 2026-12-14: add the ROSPBU OF columns so the Financial Order screen can store and show them.

### Cross-repo impact
- backend: field-access catalog 90, save whitelist, `rospbu_details` 45 keys (H-PD-PB-010)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- 9 Salesforce fields still without a column (Pais de destino, Total sin descuento, Compania, Skip Approval, Delegated Approver, Vendor e-mails 1-4)

## 2026-12-14 — ROSPBU detail values in the detail output (Feature: rospbu-field-access)
**Agent:** database-agent (PD) · **Status:** Done · **Handoffs:** H-PB-PD-001, H-PD-PB-009

### What changed
- `postgres/rospbu/types/udt_invoice_rospbu_details_result.sql`, `postgres/rospbu/functions/ufn_invoice_rospbu_details.sql` — new type and function: 31 stored ROSPBU values the invoice / rospbu_fields parts do not carry; users as `{id, name}`
- templates (detail type, get_by_code) + regenerated `rospbu/invoices/**` — new last column `rospbu_details` on `rospbu.usp_invoice_get_by_code` (list untouched)
- `postgres/deploy_schema.sql`; `postgres/tests/test_rospbu_detail_values.sql` (new)

### Why
The ROSPBU details screen could not show stored values of the field-access catalog columns (as for SJO, H-FE-BE-002).

### Cross-repo impact
- backend: read `rospbu_details` in the ROSPBU invoice extension detail fields (H-PD-PB-009)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- OF number / OF approver columns not added (user has not decided)

## 2026-12-14 — ROSPBU field access: rules, visibility, patch save, test logins (Feature: rospbu-field-access)
**Agent:** database-agent (PD) · **Status:** Done · **Handoffs:** H-PO-PD-009, H-PD-PB-008

### What changed
- `postgres/common/workflow/reference/field_access_reference_rospbu.sql` (GENERATED, 254 rules: 226 active / 28 inactive) and `field_access_visibility_rospbu.sql` (GENERATED: catalog 76 fields, screen default HIDDEN, 221 visibility rules)
- `postgres/rospbu/procedures/usp_invoice_update_fields.sql` — patch save with the field access check in the DB (like gpp / sjo; "cuit" re-points the vendor)
- `postgres/dev/workflow_test_logins_rospbu.sql` — password logins for the 8 `wft.ros.*` users (LOCAL guard); included by `workflow_test_data.sql`
- `postgres/tests/test_field_visibility_rospbu.sql` (generated), `test_invoice_update_fields_rospbu.sql`; `deploy_schema.sql` entries
- generators in `shared/tools/` (rospbu-field-access-seed.py, rospbu-visibility-seed.py, fa_visibility_run.py)

### Why
Same field-access model as GP and SJO, for the ROSPBU Invoice Details screen.

### Cross-repo impact
- backend: switch the ROSPBU save to `rospbu.usp_invoice_update_fields`; the field-access API returns the ROSPBU catalog (H-PD-PB-008)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- No ROSPBU column for the OF number, OF approvers 1-10, Plazo de Pago, vendor e-mails (listed in the report); 28 inactive rules (country / Flow Turn On / SOVI conditions)

## 2026-12-14 — SJO detail values in the detail output (Feature: sjo-field-access)
**Agent:** database-agent (PD) · **Status:** Done · **Handoffs:** H-PO-PD-008, H-PD-PB-007

### What changed
- `postgres/sjo/types/udt_invoice_sjo_details_result.sql`, `postgres/sjo/functions/ufn_invoice_sjo_details.sql` — new type and function: 27 stored SJO detail values, user refs as `{id, name}`
- `common/invoices/templates/{types/udt_invoice_detail_result,procedures/usp_invoice_get_by_code}.sql.tpl` (+ regenerated `sjo/invoices/**`) — new last column `sjo_details` on `sjo.usp_invoice_get_by_code` (SJO only; list untouched)
- `postgres/deploy_schema.sql`, `postgres/README.md` — registered / documented
- `postgres/tests/test_sjo_detail_values.sql` (new); `test_report_options.sql` — clears the user's saved language first (it failed on local data where user GP has language en)

### Why
SJO details screen showed "-" for ~27 stored columns (H-FE-BE-002).

### Cross-repo impact
- backend: read `sjo_details` in the SJO invoice extension detailFields (H-PD-PB-007)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- None

## 2026-12-14 — SJO field access: rules, visibility per role, patch save, test logins (Feature: field-access, SJO round)
**Agent:** database-agent (D2) · **Status:** Done (LOCAL only, not committed) · **Handoffs:** H-OR-DB-007, H-DB-BE-010

### What changed
- `common/workflow/reference/field_access_reference_sjo.sql` — new, GENERATED (`shared/tools/sjo-field-access-seed.py`): SJO page-logic rules
  (provisional; "Source is On Base" rules inactive: no Source column).
- `common/workflow/reference/field_access_visibility_sjo.sql` — new, GENERATED (`shared/tools/sjo-visibility-seed.py`): SJO catalog, default
  HIDDEN, READ_ONLY / HIDDEN rules per role; Indexing edit / read-only mode by status.
- `sjo/procedures/usp_invoice_update_fields.sql` — new: SJO patch save with the field-access check (same contract as the GP one).
- `dev/workflow_test_logins_sjo.sql` — new (LOCAL only): wft.sjo.* users get the seeded demo password (hash copied at run time).
- `tests/test_field_visibility_sjo.sql` (generated), `tests/test_invoice_update_fields_sjo.sql` — new. `deploy_schema.sql`, `README.md`,
  `dev/workflow_test_data.sql` (\ir).
- Generators: rules logic moved to `shared/tools/fa_rules_lib.py`, visibility SQL writer to `fa_visibility_lib.py` (GP outputs unchanged;
  GP visibility SQL only gets the refined tie guard, same result for GP).

### Why
User (O2 chat, 2026-12-14): SJO next, same approach as GP in one step.

### Cross-repo impact
- backend: SJO `/field-access` now lists the SJO catalog with default HIDDEN; new `sjo.usp_invoice_update_fields` (H-DB-BE-010).

### New env vars / dependencies / commands for the user
- Regenerate: `python shared/tools/sjo-field-access-seed.py` then `python shared/tools/sjo-visibility-seed.py`.

### Still to do / known issues
- No Source column: On Base rules inactive. Indexing edit mode = status Indexing / Indexing BU / None for both Indexing roles.

## 2026-12-14 — GP field visibility per team as in Salesforce (Feature: field-access, fix round)
**Agent:** database-agent (D2) · **Status:** Done (LOCAL only, not committed) · **Handoffs:** H-OR-DB-006, H-DB-BE-009

### What changed
- `common/workflow/tables/61_field_access_screens.sql`, `62_field_access_fields.sql` — new: default access per app x screen; field catalog.
- `common/workflow/procedures/usp_field_access_get.sql` — returns every catalog field; unmatched fields get the screen default.
- `common/workflow/reference/field_access_visibility_gp.sql` — new, GENERATED by `shared/tools/gp-visibility-seed.py` from the
  Salesforce GP details pages: GP catalog (108), `invoice_details` default HIDDEN, READ_ONLY rules per team block, role-NULL READ_ONLY
  for the shared part + "No user" block, HIDDEN rules that stop no-team rules leaking to teams (Super User: unless the owner team's block
  draws the field). Insert-only, provisional, `source_ref` `GP-VIS`.
- `tests/test_field_visibility_gp.sql` (new, generated); `tests/test_field_access.sql`, `tests/test_invoice_update_fields.sql` follow the new
  default. `deploy_schema.sql`, `README.md`.

### Why
In Salesforce each GP details page draws only the team's block; we showed all 108 fields. User decisions 2026-12-14 (O2 chat): off-block =
HIDDEN for team users, Admin sees all, no-team = "No user" block + shared, Super User = own + owner team's block.

### Cross-repo impact
- backend / frontend: `/field-access` for GP now lists every catalog field; `HIDDEN` + `is_default = true` = not drawn (H-DB-BE-009).

### New env vars / dependencies / commands for the user
- Regenerate: `python shared/tools/gp-visibility-seed.py` (after `gp-field-access-seed.py`).

### Still to do / known issues
- Record-dependent blocks (status, currency, Have PO, owner) count as drawn. SJO / ROSPBU not done.

## 2026-12-14 — GP details save with field access in the database (Feature: field-access, step 1 follow-up)
**Agent:** database-agent (D2) · **Status:** Done (LOCAL only, not committed) · **Handoffs:** H-BE-DB-003, H-DB-BE-008

### What changed
- `gpp/procedures/usp_invoice_update_fields.sql` — new: patch save of the GP Invoice Details (whitelist of ~45 columns + `cuit`),
  field-access check per changed field (Admin passes, role read in the DB), REQUIRED for sent fields, fieldErrors in DETAIL, optional
  expected version (CA409). Hand-written in `gpp/procedures/` because the invoice templates generate for all three apps.
- `tests/test_invoice_update_fields.sql` — new. `deploy_schema.sql`, `README.md` — include / docs.

### Why
B2's request H-BE-DB-003: one place for the field-access rule (the database already evaluates conditions). User decisions 2026-12-14
(O2 chat): CUIT re-points the vendor to an existing one; REQUIRED checked only for sent fields.

### Cross-repo impact
- backend: GP `PUT .../details` calls the new function (H-DB-BE-008). `gpp.usp_invoice_update_details` unchanged.

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- Found, not fixed: functions are executable by PUBLIC on local (the per-schema default-privilege REVOKE in deploy_schema.sql has no effect).

## 2026-12-14 — GP field access by team / role / status: model + seed (Feature: field-access, step 1 of 3)
**Agent:** database-agent (D2) · **Status:** Done (LOCAL only, not committed) · **Handoffs:** H-OR-DB-004, H-DB-BE-007

### What changed
- `common/workflow/tables/57_field_access_rules.sql` — UPGRADES: access also `REQUIRED`; `condition jsonb`, `source`, `source_note`,
  `is_provisional`; unique index now includes `md5(condition)`.
- `common/workflow/functions/ufn_field_access_condition_{check,match}.sql` — new: validate (typo guard against real columns,
  statuses, teams, processes) and evaluate a condition on an invoice.
- `common/workflow/procedures/usp_field_access_get.sql` — evaluates conditions; order role+status, role, status, neither, then more
  condition keys, then own role before Super-User-inherited; returns every configured field of the screen (`is_default`).
- `types/udt_field_access_result.sql` (+`is_default`), `udt_field_access_rule_{input,result}.sql`, `views/vw_field_access_rules.sql`,
  `usp_field_access_rule_{list,save}.sql` — new columns; list filters `source`, `is_provisional`.
- `common/workflow/reference/field_access_reference_gp.sql` — new, GENERATED by `shared/tools/gp-field-access-seed.py`: GP page-logic
  rules, provisional, insert-only.
- `tests/test_field_access.sql` — new. `deploy_schema.sql`, `README.md` — includes / docs.

### Why
User accepted O2's field-access plan (2026-12-14, O2 chat): GP first, process becomes a condition, structured conditions, no per-profile
rules, data seeded as provisional.

### Cross-repo impact
- backend: `usp_field_access_get` result has a new column `is_default`; rule save / list carry `condition`, `source`, `source_note`,
  `is_provisional`; access `REQUIRED`. Details in H-DB-BE-007.

### New env vars / dependencies / commands for the user
- Regenerate the GP seed: `python shared/tools/gp-field-access-seed.py` (run from the Cargill folder).

### Still to do / known issues
- SJO / ROSPBU rules; buttons / sections / line-item panels are mapped (`GP-field-map.csv`) but not seeded as field rules.

## 2026-12-11 — Sync cancellation / profile default follow the starting status (Feature: integrations)
**Agent:** database-agent (D2) · **Status:** Done (local only, not committed) · **Handoffs:** H-BE-DB-002, H-DB-BE-006

### What changed
- `common/integrations/procedures/usp_sync_page_apply.sql` — empty `onlyWhenStatusIn` = the app's starting status (was `Pending`).
- `common/integrations/procedures/usp_integration_save.sql` — no `default_status` = store the starting status.
- `common/integrations/migrations/cancel_rule_starting_status.sql` (new) — stored `["Pending"]` rules -> `[]`, audited.
- `tests/test_integrations.sql` (profile with no default and an empty cancel list; same cancel / keep assertions), `deploy_schema.sql`,
  `postgres/README.md`, `DECISIONS.md` D-DB-009.

### Why
B2 / O2: the backend templates no longer name `Pending` (user decision "Starting status").

### Cross-repo impact
- backend: send `onlyWhenStatusIn: []` and no `defaultStatus`; both now mean the starting status (H-DB-BE-006).

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- The migration changes the deployed database's profiles only when the schema is deployed there.

## 2026-12-11 — ROSPBU Super User reopen: exception to closed-is-final (Feature: workflow-engine)
**Agent:** database-agent (D2) · **Status:** Done (local only, not committed) · **Handoffs:** H-OR-DB-003, H-DB-BE-005

### What changed
- `common/workflow/tables/56_workflow_transitions.sql` (UPGRADES) — new column `reopens_closed boolean NOT NULL DEFAULT false`.
- `udt_workflow_transition_input` / `_result`, `vw_workflow_transitions`, `usp_workflow_transition_list` / `_save` — carry the flag (added last).
- `ufn_workflow_options`, `usp_invoice_transition` — a closed invoice offers / accepts only rules with the flag.
- `common/workflow/migrations/rospbu_super_user_reopen.sql` (new) — flags ROSPBU Super User Rejected / Completed -> Pending VIP.
- `tests/test_workflow_engine.sql` block 17, `deploy_schema.sql`, reference comment, `postgres/README.md`, `DECISIONS.md` D-DB-008.

### Why
User decision in the O2 chat from rules R0146 / R0152 / R0153 (brief H-OR-DB-003).

### Cross-repo impact
- backend: transition rows have a new field `reopens_closed` (H-DB-BE-005); options on closed ROSPBU invoices may show Pending VIP for the Super User.

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- None

## 2026-12-11 — Open items: several teams, members list, ROSPBU Indexing, closed final, sync start (Feature: workflow-engine)
**Agent:** database-agent (D2) · **Status:** Done (local only, not committed) · **Handoffs:** H-OR-DB-002, H-DB-BE-004

### What changed
- `common/apps/tables/07_app_team_members.sql` (UPGRADES) — unique (module, team, e-mail); `usp_team_member_add` CA409 only for the same team.
- `common/apps/procedures/usp_app_member_list.sql`, `types/udt_app_member_list_result.sql` (new) — members with team and workflow roles.
- `common/workflow/reference/workflow_reference_rospbu.sql` — "any user -> Indexing" replaced by owning-team rows per team role;
  `common/workflow/migrations/rospbu_any_user_indexing_off.sql` (new) deactivates the old ANY_USER row.
- `ufn_workflow_options`, `usp_invoice_transition`, `usp_workflow_transition_save` — closed statuses are final.
- `templates/procedures/usp_sync_invoice_apply.sql.tpl` (+3 generated) — new synced invoices start in the initial workflow state.
- `tests/test_workflow_engine.sql` block 16, `tests/test_integrations.sql` (expected start status and cancellation rule follow GP's initial state),
  `dev/workflow_test_data.sql` (membership per team), `deploy_schema.sql`, `postgres/README.md`, `DECISIONS.md` D-DB-004..007.

### Why
The user's four decisions (O2 chat, brief H-OR-DB-002) and F2's members tab.

### Cross-repo impact
- backend: members API on `usp_app_member_list` + existing add / remove; CA400 texts for closed invoices; sync ignores `default_status` (H-DB-BE-004).
- frontend: Configuration > Statuses must stay: `app.statuses` is the status vocabulary (FKs from invoices and workflow states).

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- Marking a state closed does not deactivate rules that start from it (they are simply never offered).

## 2026-12-11 — Process list returns is_active (Feature: workflow-engine)
**Agent:** database-agent (D2) · **Status:** Done (local only, not committed) · **Handoffs:** H-BE-DB-001, H-DB-BE-003

### What changed
- `postgres/common/workflow/types/udt_application_process_result.sql` (new) — the five columns of `udt_master_data_option_result` + `is_active`.
- `usp_application_process_list`, `usp_application_process_save` — return the new type; `is_active` = process and link both active.
- `deploy_schema.sql`, `tests/test_workflow_engine.sql` (block 15c; block 14 "every reference row has a source" now ignores rows made in the admin screens, which have a creator), `postgres/README.md`.

### Why
B2 / F2: with `p_include_inactive = true` the Processes tab could not tell inactive rows from active ones.

### Cross-repo impact
- backend: map `is_active` to `isActive` on processes (H-DB-BE-003). Existing columns unchanged.

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- None

## 2026-12-11 — Phase 1 fixes: assignee actor check, initial-state create, process id (Feature: workflow-engine)
**Agent:** database-agent (D2) · **Status:** Done (local only, not committed) · **Handoffs:** H-OR-DB-001, H-DB-BE-002

### What changed
- `postgres/common/workflow/procedures/usp_invoice_assignee_set.sql` — refuses (CA400) unless the actor is an active Admin or holds a non-ANY_USER role with a current workflow option on the invoice.
- `postgres/common/workflow/functions/ufn_workflow_initial_status.sql`, `ufn_workflow_has_initial_status.sql` (new) — initial status of an application.
- `postgres/common/invoices/templates/procedures/usp_invoice_create_batch.sql.tpl` — a new invoice starts in an initial workflow state; no status = the first one; other statuses CA400. Apps without initial states keep `Pending`.
- `postgres/common/workflow/procedures/usp_workflow_config_set_active.sql` — `process` accepts the process id shown by `usp_application_process_list` (link id still accepted).
- Generated `<app>/invoices/procedures/usp_invoice_create_batch.sql`; `deploy_schema.sql`; `tests/test_workflow_engine.sql` block 15; `postgres/README.md`.

### Why
B2 REQUESTs 1-3 (H-OR-DB-001): assigning users must not be open to anyone (security); create must not bypass the workflow's start state; process deactivation used an id the API never shows.

### Cross-repo impact
- backend: create must stop sending the constant `Pending` (now CA400 for GP / SJO / ROSPBU); send no status. Assignee route may leave admin-only. Process DELETE can use the listed id. (H-DB-BE-002)

### New env vars / dependencies / commands for the user
- None

### Still to do / known issues
- B2 REQUESTs 4 (one team per module) and 5 (get-by-id) not done; await the user.
- Integration sync still creates invoices in the profile's `default_status` (default `Pending`, not a GP initial state); whether profile save should require an initial state is a user decision.

## 2026-12-11 — Workflow configuration core and status engine (Feature: phase1-workflow-engine)
**Agent:** Database-2 (database-agent) · **Status:** Done, verified on LOCAL scratch databases only (deploy x2 + tests); not applied to cargill_dev or the deployed DB · **Handoffs:** INFO to Backend-2 (via the user)

### What changed
- `postgres/common/workflow/tables/50_…60_*.sql` — new tables: workflow_settings, application_teams, application_processes,
  workflow_roles, workflow_states, workflow_guards (+ 14 system guard rows), workflow_transitions, field_access_rules,
  invoice_assignees, invoice_status_history, workflow_config_audit.
- `postgres/common/workflow/{types,functions,views,procedures,triggers}/` — 18 udt types, 6 ufn helpers (incl. audit trigger
  function), 2 views, 20 `app.usp_*` functions (engine, options, field access, history, config CRUD, audit list, assignee set).
- `postgres/common/workflow/migrations/widen_status_codes.sql` — status codes varchar(20) -> varchar(60), run after the view drop.
- `postgres/common/workflow/reference/` — insert-only GP / SJO / ROSPBU reference data from the BRDs (5.3, 5.4.7, 5.6), each row with `source_ref`.
- Invoice templates: `row_version` (all apps), `stage` (GP), `flow_turn_down` (ROSPBU) in UPGRADES; `row_version` bumped by every
  invoice write; `row_version` + `stage` added to `vw_invoice_summary` and `app.udt_invoice_result`; `udt_invoice_input.status` varchar(60);
  `usp_invoice_update_status` / `usp_invoice_send_to_previous_team` marked deprecated. Regenerated; `--check` clean.
- `postgres/deploy_schema.sql` — includes all of the above. `postgres/tests/test_workflow_engine.sql` — new.
- `postgres/README.md`, `CLAUDE.md` — workflow section; PK line fixed to uuid.
- Reference data aligned with the sandbox picklists / queue labels: `Pending OF Creation` / `Pending OF Approval` codes, app-prefixed ROSPBU / SJO teams, all 25 ROSPBU Estado values.
- `postgres/common/shared/migrations/repoint_legacy_fks.sql` — new: repoints 6 keys that still referenced the legacy `app.users` to `app_auth.users` and drops `fk_mailbox_emails_invoice` (fixes Add Member, integration and mailbox writes on pre-split databases); in `deploy_schema.sql` after the tables.
- `postgres/dev/workflow_test_data.sql` — new, LOCAL ONLY: 34 test users + 63 workflow test invoices built from the sandbox picklists and BRD flows (refuses a non-local server).
- `postgres/tools/generate-app-invoice-sql.cjs` — section text inserted with a replacer function (`$$` inside a `{{#app}}` section was turned into `$`).

### Why
Phase 1 brief (`shared/handoffs/phase1-database-2.md`): every status change decided by configuration rows and enforced by one DB function.
Design approved by the user 2026-12-11 (D1–D5 as recommended), see `shared/project-details/database-2-continuity.md`.

### Cross-repo impact
- backend: new `app.usp_*` functions; invoice results carry `row_version` and `stage` (new keys only); old status functions deprecated.

### New env vars / dependencies / commands for the user
- None. Run deploy twice + `tests/test_workflow_engine.sql` on a disposable local PostgreSQL.

### Still to do / known issues
- Legacy tables (`app.users`, `app.invoices`, ...) still exist on pre-split databases; removing them needs approval. Field access reference rows not seeded (model + functions only). Unmapped BRD rows listed in the continuity file.
- `app_team_members` unique (module, e-mail) still limits a user to one team per module.

---

## 2026-11-25 — User team assignment (Feature: users-team)
**Agent:** database-agent · **Status:** Done (not deployed; nothing executed against any DB) · **Handoffs:** none (BE + FE changed in the same task, user-requested)

### What changed
- `auth/tables/01_users.sql` — UPGRADES: `team_id uuid NULL` + `ix_users_team`
- `common/master-data/tables/05_teams.sql` — UPGRADES: guarded `fk_users_team` (app_auth.users.team_id → app.teams.id, ON DELETE SET NULL); lives here because app.teams is created after users
- `auth/views/vw_user_summary.sql` — adds `team_id`, `team_name` (LEFT JOIN app.teams)
- `auth/types/udt_user_result.sql`, `udt_user_list_result.sql` — add `team_id`, `team_name`
- `usp_user_create` — new `p_team_id uuid DEFAULT NULL` (must be an active team, CA400)
- `usp_user_update` — new `p_team_id`, `p_clear_team boolean DEFAULT false`; keeping an already-assigned deactivated team is allowed
- `usp_user_get_by_id`, `usp_user_list` — return the team columns

### Why
Settings > Users: a user belongs to at most one team, chosen from the existing Settings > Configuration > Teams (app.teams).

### Cross-repo impact
- backend: signature/type changes are already wired in `users.dal.ts`. Deploy DB and API together.

### New env vars / dependencies / commands for the user
- Run `deploy_schema.sql` (user).

### Still to do / known issues
- Not related to the per-app access list `app.app_team_members` (Team Assignment); that list is unchanged.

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

## 2026-12-11 PD: report builder v2 (H-PO-PD-001), NOT yet run on a database
Added GP PO tables, report kinds GP_PO_LINES / GP_PO_IMPUTATION, definition v2 (filter lists, relative dates, filter logic, 2 groupings with date
granularity, column summaries, overrides, all rows export), range list, folders + shares, report user groups + entries (Malt rule as data),
DateStyle-independent date parsing. See README "Report builder v2".

## 2026-12-13 PD: Salesforce run-page options (H-PO-PD-003)
Fiscal ranges + Next N / Current-and-Previous / N-ago variants, week start by user language, fiscal year start setting (report_settings),
usp_report_options (date fields, ranges, Show labels, groupable + summary fields), new date granularities, run-time placeholder filters,
usp_report_range_list(p_user_id) with fixed_n / group_name / d_from / d_to. Tests: test_report_options.sql. Deployed + tested on LOCAL only.
