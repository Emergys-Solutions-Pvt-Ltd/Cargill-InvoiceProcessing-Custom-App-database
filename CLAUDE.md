# Database repo rules (PostgreSQL / Supabase)

Also follow the workspace rules in `../CLAUDE.md`. Owner agent: database-agent (`DB`).

## What this repo is
SQL scripts for Supabase / PostgreSQL 14+. There is no migration tool: `postgres/deploy_schema.sql` is one
idempotent script that includes ~180 files via `\ir` in one transaction. It DROPS and RECREATES every
`usp_` / `ufn_` / `vw_` / `udt_` object on each run.

Schemas: **`latam_v3` only on branch `latam-v3`** (names carry the old schema as prefix: `app_*`, `app_auth_*`, `gpp_*`, `sjo_*`, `rospbu_*`; see `shared/project-details/latam-v3/NAME-MAP.csv`). The old schemas `app`, `app_auth` (never `auth` — Supabase reserves it), `gpp`, `sjo`, `rospbu`, `"LATAM_V2"` are not touched by the v3 deploy; `postgres/migrations/migrate_to_latam_v3.sql` copies their data.

## Folder layout
- `postgres/latam_v3/{extensions,types,tables,views,materialized_views,functions,trigger_functions,triggers,sequences}/` mirrors the
  Postgres catalog: FLAT folders, ONE object per file, file name = object name without schema (`functions/usp_gpp_invoice_list.sql`).
  A table file keeps its own indexes, constraints and guarded UPGRADES; `triggers/` holds the CREATE TRIGGER files (deployed last).
- `postgres/seed/` demo + reference data; `postgres/migrations/` one-time data moves (not in the deploy); `postgres/dev/` dev-only data.
- `postgres/tools/templates/<folder>/<name>.sql.tpl` → generated into `latam_v3/<folder>/` (seed → `seed/`). **Edit templates only.**
- `postgres/tests/test_<area>.sql` — ASSERT blocks in a transaction that rolls back.
- `postgres/tools/generate-app-invoice-sql.cjs` — the generator.
- Old path → new path: `shared/project-details/latam-v3/DB-PATH-MAP.csv`.

## How to change things
| Change | How |
|---|---|
| Add/alter a column, constraint, index | Append a guarded statement to the table file's `-- ---- UPGRADES ----` section (`ADD COLUMN IF NOT EXISTS`, `DO $$ IF NOT EXISTS …`). Never edit the CREATE block. |
| New table | New `latam_v3/tables/<table>.sql`; add its `\ir` line to `deploy_schema.sql` in dependency order; add seed data to `seed/seed.sql` if demo data is wanted. |
| New/changed function, type, view | Edit/create the file in the matching `latam_v3/` folder (one object, name = object name); add new files to `deploy_schema.sql` after dependencies. |
| Per-app invoice structure | Edit `.sql.tpl`, run `node postgres/tools/generate-app-invoice-sql.cjs`, then `… --check`. |
| One-time data move | New file in `postgres/migrations/`, descriptive name. Never edit applied ones. |

## Naming
- Table files `<table>.sql` (order lives in `deploy_schema.sql`); tables snake_case plural, schema-qualified.
- PK `id uuid DEFAULT gen_random_uuid()` (converted from integer identity, D-025); FK `<entity>_id`; booleans `is_*` / `has_*`;
  timestamps `*_at timestamptz(0)`; actors `*_by`; `created_at` / `updated_at` default `now()`.
- Functions `usp_<entity>_<action>` (e.g. `usp_team_member_add`); helpers `ufn_*`.
- Parameters `p_*`; locals `v_*`.
- Types: input `udt_<entity>_input` (passed as `jsonb`, unpacked with `jsonb_populate_recordset`);
  output `udt_<entity>_result`; paged `udt_<entity>_list_result` with `total_items, total_pages, page, page_size` on every row.
- Views `vw_*`.
- Constraints/indexes `<prefix>_<table>_<detail>`: `pk_ fk_ ck_ uq_ ix_` (e.g. `fk_cities_state`).
  `uq_` vs `ux_` is undecided — see `../DECISIONS.md` "To confirm"; ask before choosing.

## Workflow engine (phase 1, `app_workflow_*` tables and `usp_workflow_*` / `usp_invoice_transition` in `latam_v3/`)
- Status moves go only through `app.usp_invoice_transition(p_app, p_invoice_id, p_transition_id, p_to_status, p_user_id,
  p_payload, p_expected_version)`; options via `app.usp_workflow_options_get(p_app, p_invoice_id, p_user_id)`; field access via
  `app.usp_field_access_get(p_app, p_invoice_id, p_user_id, p_screen)`; history via `app.usp_invoice_status_history_list(p_app, p_invoice_id)`.
  Full list in `postgres/README.md`. `<app>.usp_invoice_update_status` / `usp_invoice_send_to_previous_team` are deprecated.
- Every invoice write bumps `row_version`. Writes that should be audited set `set_config('app.user_id', p_user_id::text, true)`.
- Workflow rules are rows: change the reference files (`seed/workflow_reference_*.sql` and `seed/field_access_*.sql`, insert-only, each row with `source_ref`), never hard-code a status in a function.

## Rules
- Errors: `RAISE EXCEPTION '<user-facing message>' USING ERRCODE = 'CA400' | 'CA404' | 'CA409'` only.
- Functions are not executable by PUBLIC. Compare search text and emails case-insensitively.
- Master data is deleted only when unreferenced (else CA409; deactivate instead).
- Changing a `usp_*` / `udt_*` signature breaks the backend immediately on deploy → handoff to BE + user approval first.
- Never drop/rename tables or columns without approval.

## Protected — do not edit / do not run
- Do not edit: the generated files (`latam_v3/**/{usp,udt,vw,trg}_{gpp,sjo,rospbu}_*`, `{gpp,sjo,rospbu}_invoice*` tables, `seed/seed_<app>_*`), existing CREATE blocks, applied `migrations/*.sql`.
- Sensitive data: `app_auth.users.password_hash`, `app.integrations.secret_ciphertext`.
- Do not run: `reset_schema.sql` (drops all 5 schemas), `seed/seed.sql` (known demo passwords), `drop_app_invoices.sql`,
  `docker-init.sh`, `deploy_schema.sql` against Supabase. Every `psql` command needs the user's approval.

## Commands
- Generate: `node postgres/tools/generate-app-invoice-sql.cjs` · Check: `… --check`
- Deploy (USER runs): `psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/deploy_schema.sql` (sslmode=require; password via PGPASSWORD / ~/.pgpass)
- Test (local DB only, with approval): `psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/tests/test_integrations.sql`

## Known issues (don't "fix" without a task)
README is partly outdated (mailbox tables, `sqlserver/`, `../shared/handoffs/database.md`, location of
`usp_integration_invoices_without_attachment`); stray design note at the end of `latam_v3/tables/app_mailbox_email_attachments.sql`;
table numbers are gone from file names (order = `deploy_schema.sql`).
