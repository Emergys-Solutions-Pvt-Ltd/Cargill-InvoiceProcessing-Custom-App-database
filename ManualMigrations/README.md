# Manual migrations

Changes the declarative diff cannot express safely. The pipeline runs them (`Build/migrate.sh`, steps
`<env>-migrate` in `.vela.yml`): each file **once per database**, in file-name order, recorded in
`dbproject.migration_history` (file, sha256, phase, applied / baselined, when, by whom, commit).

| When | How |
|---|---|
| pre-deployment (default) | before the plan. DEV: automatically on every merge to `dev`. UAT / PROD: listed in the plan (part of the digest); they run only in a deployment with `run_migrations=true`, which re-plans and stops before applying: review the new digest, then create the normal deployment with it. |
| post-deployment (`-- Phase: post-deployment` in the header) | at the end of `Build/deploy.sh apply`, after the schema and reference data. |
| empty database | nothing runs: the files are recorded as `baselined` (the bootstrap installs the final schema). |

By hand: `Build/deploy.sh migrate <env>` (pre), `Build/migrate.sh status`, and for a database that already ran
files by hand `Build/migrate.sh baseline Schema/<file>.sql` (records every file up to it without running it).

| Folder | Use for |
|---|---|
| `Schema/` | renames (`ALTER TABLE ... RENAME COLUMN / TO`), type conversions that need data handling, one-time structural moves |
| `Data/`   | backfills and data fixes (expand-and-contract step 3), large updates done in batches |

Rules
- File name `YYYY-MM-DD_<short_description>.sql`; header states the environment(s), *before* / *after* deployment, and how to verify.
- Idempotent where possible (`IF EXISTS` guards): databases migrated by hand before the pipeline ran them run them again once.
- The pipeline runs each file in one transaction with its history row: no `BEGIN` / `COMMIT` in the file. A file that
  must not run in a transaction (batches, `CREATE INDEX CONCURRENTLY`) says `-- Transaction: none` in its header and
  must be re-runnable (its row is written after it succeeds).
- After a rename, update the object file the same way: the next plan must be empty for that object.
- Never edit a file that has been run anywhere; add a new one.

Typical rename (no data loss):
1. `ManualMigrations/Schema/2026-12-01_rename_erp_description.sql`: `ALTER TABLE sjo.erp_systems RENAME COLUMN description TO details;`
2. Change `postgres/sjo/tables/30_erp_systems.sql` and every function using the column.
3. Merge: the pipeline runs the migration, then plans: the plan shows only the function changes.

| File | Status |
|---|---|
| `Schema/2026-11-12_ids_to_uuid.sql` | integer keys -> uuid. Applied to the existing (Supabase DEV) database on 2026-11-12; no-op on converted or empty databases. Kept for databases restored from older backups. |
| `Schema/2026-12-10_move_reports_to_LATAM_V2.sql` | app.reports / report_views / report_subscriptions -> "LATAM_V2" (rows kept, old report functions and types in app dropped). Run before the deployment that manages "LATAM_V2". Applied to Supabase DEV on 2026-12-10. |
| `Schema/2026-12-16_revoke_public_execute.sql` | EXECUTE on the managed schemas' functions revoked from PUBLIC (the per-schema default privileges never did it). Pre-deployment, run by the pipeline; baselined on new databases. Not yet applied anywhere. |
