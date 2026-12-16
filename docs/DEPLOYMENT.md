# Deployment runbook

## 1. One-time setup (repository admin)

| Item | Action |
|---|---|
| Branches | create `dev` and `uat` from `main`; protect `dev`, `uat`, `main` (PR + passing Vela build required) |
| Vela repo | enable events `push`, `pull_request`, `deployment`; fork PR policy "Always Require Approval" |
| Tool image | build `Docker/Dockerfile`, push to the registry Vela can pull from, replace every `TOOLS_IMAGE` in `.vela.yml` with the pushed reference (tag **and** digest) |
| Secrets | repo secrets (engine native) `dev_db_host dev_db_port dev_db_name dev_db_user dev_db_password` and the same for `uat_` and `prod_`. Allowed events: **push, deployment only** (never pull_request). Restrict to the tool image. |
| DB users | one deployment role per environment that owns the managed schemas (`app`, `app_auth`, `gpp`, `sjo`, `rospbu`, `"LATAM_V2"`, plus `dbproject` for the migration history). Not the RDS master user and not the application's login. The application's login role is created by the DBA and named in `APP_RUNTIME_ROLE` (`config/environments/<env>.env`): every apply grants it what the API needs (`Build/grants.sh`). |
| Who approves | creating a Vela deployment = approving it. Limit GitHub write access on this repo to the release owners. |

```bash
vela add secret --engine native --type repo --org Emergys-Solutions-Pvt-Ltd --repo Cargill-InvoiceProcessing-Custom-App-database --name prod_db_password --value @prod_db_password.txt --event push --event deployment
```

### AWS RDS for PostgreSQL (target of DEV / UAT / PROD)

| Item | Setting |
|---|---|
| Engine | RDS for PostgreSQL **17** (or Aurora PostgreSQL 17); parameter group default is fine |
| Endpoint | the instance endpoint (Aurora: cluster **writer** endpoint), port 5432 -> secret `<env>_db_host` / `<env>_db_port`. Never RDS Proxy or a reader endpoint: deployments need session state (search_path, lock timeouts, multi-statement transactions). |
| Network | the Vela workers reach the endpoint: same VPC or peering / Transit Gateway, the RDS security group allows 5432 from the worker subnets. Keep the instance private (Publicly accessible = No). |
| TLS | `DB_SSLMODE=verify-full` with the RDS CA bundle baked into the tool image (`/etc/ssl/certs/rds-global-bundle.pem`). Set `rds.force_ssl=1` in the parameter group. |
| Roles | run once per database as the master user (never stored in Vela), then store the deploy role's password as `<env>_db_password`: |

```sql
CREATE ROLE latam_deploy LOGIN PASSWORD '<from Secrets Manager>';
CREATE ROLE latam_app    LOGIN PASSWORD '<from Secrets Manager>';   -- APP_RUNTIME_ROLE=latam_app
GRANT latam_deploy TO CURRENT_USER;                                  -- lets the master user manage its objects
CREATE DATABASE latam_invoice OWNER latam_deploy;                    -- owner: may create the schemas
```

The first deployment to the empty database is a bootstrap (`schema.sql` in one transaction, reference data,
ManualMigrations recorded as `baselined`). Data from the earlier Supabase database is not copied by the pipeline:
move it once with `pg_dump --data-only` of the managed schemas / `pg_restore` before go-live.

The backend then connects as `latam_app` with `DB_SSL=verify-full` and `DB_SSL_CA` = the same RDS bundle.

## 2. Normal release

1. **PR to `dev`** - Vela builds and validates. Reviewers read the diff of the SQL files.
2. **Merge to `dev`** - Vela plans and applies DEV automatically. If the plan contains drops the apply step stops
   (exit 3); review `destructive-changes.json` and re-run as a deployment:
   ```bash
   vela add deployment --org Emergys-Solutions-Pvt-Ltd --repo Cargill-InvoiceProcessing-Custom-App-database --target dev --ref dev --parameter allow_destructive=true
   ```
3. **PR `dev` -> `uat`, merge** - the `uat-plan` step prints `plan digest : <sha256>` and publishes
   `deployment.sql`, `deployment-summary.json`, `destructive-changes.json`. Review them.
4. **Approve UAT** by creating the deployment with that digest:
   ```bash
   vela add deployment --org Emergys-Solutions-Pvt-Ltd --repo Cargill-InvoiceProcessing-Custom-App-database --target uat --ref uat --parameter approved_plan_digest=<sha256>
   ```
   The deployment build plans again; if anything changed (new commit, target drift) the digest differs and
   nothing is applied (exit 3) - review the new plan. Otherwise it applies exactly the reviewed steps.
5. **PR `uat` -> `main`, merge, review the PROD plan, create the `prod` deployment** the same way (`--ref main`).

**Manual migrations** (`ManualMigrations/`, see its README). DEV runs pending ones automatically before the plan
(`dev-migrate`). For UAT / PROD the plan lists them (`pending migrations` in the step log, `migrations.json`,
part of the digest). Review the files, then:
```bash
vela add deployment --org Emergys-Solutions-Pvt-Ltd --repo Cargill-InvoiceProcessing-Custom-App-database --target uat --ref uat --parameter run_migrations=true
```
That build runs the pre-deployment migrations, plans again and stops before applying (status `migrated`).
Review the new digest from its `uat-plan` step and create the normal deployment with `approved_plan_digest`.
Post-deployment migrations run at the end of that apply.

Every build artifact and report carries repository, branch, commit SHA, environment and plan digest.

## 3. Running by hand (break-glass / local)

All scripts run in the tool image. Credentials come from the environment, never from arguments.

```bash
docker run --rm -it -v "$PWD:/workspace" --env-file /secure/prod.env -e BUILD_DB_HOST=<disposable-pg> -e BUILD_DB_USER=postgres latam-invoice-db-tools:1.0.0 bash -c "Build/validate-schema.sh && Build/deploy.sh plan prod"
```

`/secure/prod.env` holds `DB_HOST DB_PORT DB_NAME DB_USER DB_PASSWORD` and is never committed.
Then `Build/deploy.sh apply prod` with `APPROVED_PLAN_DIGEST=<digest>` (and `ALLOW_DESTRUCTIVE=true` if reviewed).

## 4. Exit codes

| Code | Meaning | Typical fix |
|---|---|---|
| 0 | success | - |
| 1 | error (pgschema / psql failure, apply failed) | read `Artifacts/logs/apply.log`; failed transactional groups are rolled back |
| 2 | usage / configuration (missing variable, unknown environment) | set the variable |
| 3 | approval required / plan rejected (no or wrong digest, destructive steps, pending migrations) | review, pass `approved_plan_digest` / `allow_destructive` / `run_migrations` |
| 4 | cannot connect to the target | network, credentials, sslmode |
| 5 | validation failed (build, lint, clean install, verification, drift) | see the named report |

## 5. Troubleshooting

| Symptom | Cause / action |
|---|---|
| `... is not listed in postgres/objects.sql` | add the `\ir` line |
| `references X defined later in objects.sql` | move the line after its dependency |
| `does not round-trip through pgschema` | an object kind pgschema cannot reproduce; see `Artifacts/logs/validate-schema.log` |
| `schema fingerprint mismatch` on apply | the target changed after planning: plan again, review again |
| `... was changed after it ran on this database` | an applied ManualMigrations file was edited: restore it, put the change in a new file |
| `pre-deployment migration(s) not run yet` | run `Build/deploy.sh migrate` (UAT / PROD: deployment with `run_migrations=true`), then plan again |
| `schema(s) X do not exist on the target` | new schema: add it to `predeploy/00_schemas.sql`, run `Build/deploy.sh predeploy <env>`, plan again |
| verify reports drift | someone changed the target by hand; the next plan shows how to bring it back (drops need approval) |
| `CREATE INDEX CONCURRENTLY` interrupted | an invalid index remains; re-run the deployment: pgschema adopts or rebuilds it |

## 6. Rollback

Schema deployments are not automatically reversible and no "down" script is generated.

- **Failed apply**: each transactional group is rolled back; earlier schemas (in `MANAGED_SCHEMAS` order) and
  non-transactional steps (concurrent indexes) stay applied. Fix forward, or revert the commit and redeploy.
- **Bad but successful release**: revert the commit in Git and deploy again - the diff brings the schema
  back for code objects (functions, views, types, indexes). Dropped columns / tables are **not** restored by a
  revert: restore from an RDS snapshot or point-in-time restore (to a new instance, then copy the data back).
- **Before PROD releases with destructive steps**: take a manual RDS snapshot (automated backups / PITR stay on), and
  prefer expand-and-contract so every single release is backward compatible with the previous application version.
