# Database repo rules (PostgreSQL / Supabase)

Also follow the workspace rules in `../CLAUDE.md`. Owner agent: database-agent (`DB`).

## What this repo is
SQL scripts for Supabase / PostgreSQL 14+. There is no migration tool: `postgres/deploy_schema.sql` is one
idempotent script that includes ~180 files via `\ir` in one transaction. It DROPS and RECREATES every
`usp_` / `ufn_` / `vw_` / `udt_` object on each run.

Schemas: **`latam_v3` only on branch `latam-v3`** (names carry the old schema as prefix: `app_*`, `app_auth_*`, `gpp_*`, `sjo_*`, `rospbu_*`; see `shared/project-details/latam-v3/NAME-MAP.csv`). The old schemas `app`, `app_auth` (never `auth` — Supabase reserves it), `gpp`, `sjo`, `rospbu`, `"LATAM_V2"` are not touched by the v3 deploy; `postgres/migrate_to_latam_v3.sql` copies their data.

## Folder layout
- `postgres/<module>/{tables,types,functions,procedures,views,migrations}`, one object per file.
  Modules: `auth/`, `common/{shared,apps,master-data,lookups,invoices,attachments,integrations}`, `gpp/`, `sjo/`, `rospbu/`.
- `common/invoices/templates/*.sql.tpl` → generated into `<app>/invoices/**`. **Edit templates only.**
- `tests/test_<area>.sql` — ASSERT blocks in a transaction that rolls back.
- `tools/generate-app-invoice-sql.cjs` — the generator.

## How to change things
| Change | How |
|---|---|
| Add/alter a column, constraint, index | Append a guarded statement to the table file's `-- ---- UPGRADES ----` section (`ADD COLUMN IF NOT EXISTS`, `DO $$ IF NOT EXISTS …`). Never edit the CREATE block. |
| New table | New `NN_<table>.sql` (next number, dependency order) in the right module's `tables/`; add to `deploy_schema.sql`; add seed data to `seed.sql` if demo data is wanted. |
| New/changed function, type, view | Edit/create the file (name = object name); add new files to `deploy_schema.sql` after dependencies. |
| Per-app invoice structure | Edit `.sql.tpl`, run `node postgres/tools/generate-app-invoice-sql.cjs`, then `… --check`. |
| One-time data move | New file in `<module>/migrations/`, descriptive name. Never edit applied ones. |

## Naming
- Tables `NN_<table>.sql`; tables snake_case plural, schema-qualified.
- PK `id uuid DEFAULT gen_random_uuid()` (converted from integer identity, D-025); FK `<entity>_id`; booleans `is_*` / `has_*`;
  timestamps `*_at timestamptz(0)`; actors `*_by`; `created_at` / `updated_at` default `now()`.
- Functions `usp_<entity>_<action>` (e.g. `usp_team_member_add`); helpers `ufn_*`.
- Parameters `p_*`; locals `v_*`.
- Types: input `udt_<entity>_input` (passed as `jsonb`, unpacked with `jsonb_populate_recordset`);
  output `udt_<entity>_result`; paged `udt_<entity>_list_result` with `total_items, total_pages, page, page_size` on every row.
- Views `vw_*`.
- Constraints/indexes `<prefix>_<table>_<detail>`: `pk_ fk_ ck_ uq_ ix_` (e.g. `fk_cities_state`).
  `uq_` vs `ux_` is undecided — see `../DECISIONS.md` "To confirm"; ask before choosing.

## Workflow engine (phase 1, `common/workflow/`)
- Status moves go only through `app.usp_invoice_transition(p_app, p_invoice_id, p_transition_id, p_to_status, p_user_id,
  p_payload, p_expected_version)`; options via `app.usp_workflow_options_get(p_app, p_invoice_id, p_user_id)`; field access via
  `app.usp_field_access_get(p_app, p_invoice_id, p_user_id, p_screen)`; history via `app.usp_invoice_status_history_list(p_app, p_invoice_id)`.
  Full list in `postgres/README.md`. `<app>.usp_invoice_update_status` / `usp_invoice_send_to_previous_team` are deprecated.
- Every invoice write bumps `row_version`. Writes that should be audited set `set_config('app.user_id', p_user_id::text, true)`.
- Workflow rules are rows: change the reference files (`common/workflow/reference/*.sql`, insert-only, each row with `source_ref`), never hard-code a status in a function.

## Rules
- Errors: `RAISE EXCEPTION '<user-facing message>' USING ERRCODE = 'CA400' | 'CA404' | 'CA409'` only.
- Functions are not executable by PUBLIC. Compare search text and emails case-insensitively.
- Master data is deleted only when unreferenced (else CA409; deactivate instead).
- Changing a `usp_*` / `udt_*` signature breaks the backend immediately on deploy → handoff to BE + user approval first.
- Never drop/rename tables or columns without approval.

## Protected — do not edit / do not run
- Do not edit: `<app>/invoices/**` (generated), existing CREATE blocks, applied `*/migrations/*.sql`.
- Sensitive data: `app_auth.users.password_hash`, `app.integrations.secret_ciphertext`.
- Do not run: `reset_schema.sql` (drops all 5 schemas), `seed.sql` (known demo passwords), `drop_app_invoices.sql`,
  `docker-init.sh`, `deploy_schema.sql` against Supabase. Every `psql` command needs the user's approval.

## Commands
- Generate: `node postgres/tools/generate-app-invoice-sql.cjs` · Check: `… --check`
- Deploy (USER runs): `psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/deploy_schema.sql` (sslmode=require; password via PGPASSWORD / ~/.pgpass)
- Test (local DB only, with approval): `psql "<conn>" -v ON_ERROR_STOP=1 -f postgres/tests/test_integrations.sql`

## Known issues (don't "fix" without a task)
README is partly outdated (mailbox tables, `sqlserver/`, `../shared/handoffs/database.md`, location of
`usp_integration_invoices_without_attachment`); stray design note at the end of `tables/31_mailbox_email_attachments.sql`;
`postgres/functions/` is empty; table numbering has gaps (10–13, 21–22, 27).
