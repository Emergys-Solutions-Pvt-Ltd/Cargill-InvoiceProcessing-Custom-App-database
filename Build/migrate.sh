#!/usr/bin/env bash
# =====================================================================================================
# migrate.sh - run the ManualMigrations files that a target database has not run yet.
#
#   Build/migrate.sh status            read-only: Artifacts/migrations.json (pending / applied / changed)
#   Build/migrate.sh run pre|post      run the pending migrations of that phase
#   Build/migrate.sh baseline <file>   record every migration up to <file> (e.g. Schema/2026-12-10_x.sql)
#                                      as run, without running it (databases migrated by hand before)
#
# History: dbproject.migration_history on the target (schema dbproject is not a managed schema, so plans
# never touch it); created by the first run. One row per file: path, sha256 (line endings ignored), phase,
# applied | baselined, when, by whom, environment, commit.
#
# Rules
#   - order: file name (YYYY-MM-DD_...), Schema/ before Data/ on the same name
#   - phase: header line "-- Phase: post-deployment" runs after the schema deployment; default pre-deployment
#   - each file runs in ONE transaction together with its history row, under an advisory lock (a second run
#     waits, then skips it). "-- Transaction: none" in the header runs it without a transaction (batches,
#     CREATE INDEX CONCURRENTLY): it must be idempotent, the row is written after it succeeds.
#   - an applied file whose content changed stops everything (exit 5): add a new file instead
#   - empty target (no object in a managed schema): nothing runs, every file is baselined - the bootstrap
#     installs the final schema, which already contains what the migrations did
#   - REQUIRE_PLAN_APPROVAL=true (uat, prod): pre-deployment migrations run only with RUN_MIGRATIONS=true
#     (Vela deployment parameter run_migrations); after they ran, the same build re-plans and deploy.sh
#     apply stops (Artifacts/migrations-ran) so the new plan is reviewed before it is applied.
# =====================================================================================================
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

MODE="${1:-}"; ARG="${2:-}"
[[ "$MODE" =~ ^(status|run|baseline)$ ]] || die "$EXIT_USAGE" "usage: Build/migrate.sh status | run pre|post | baseline <file>"
[[ "$MODE" != run || "$ARG" =~ ^(pre|post)$ ]] || die "$EXIT_USAGE" "usage: Build/migrate.sh run pre|post"
load_environment ""
git_info
require_tools psql
check_target_connection

MIG_DIR="$ROOT_DIR/${MIGRATIONS_DIR:-ManualMigrations}"
MIG_JSON="$ARTIFACTS_DIR/migrations.json"
RUN_MIGRATIONS="${RUN_MIGRATIONS:-${DEPLOYMENT_PARAMETER_RUN_MIGRATIONS:-false}}"
MIG_LOG="$LOG_DIR/migrate.log"
LOCK_KEY=7215034811   # pg_advisory_xact_lock key of this project's migrations

history_exists() { [[ "$(psql_target -Atc "SELECT to_regclass('dbproject.migration_history') IS NOT NULL")" == t ]]; }

ensure_history() {
  psql_target -1 >>"$MIG_LOG" 2>&1 <<'SQL'
CREATE SCHEMA IF NOT EXISTS dbproject;
REVOKE ALL ON SCHEMA dbproject FROM PUBLIC;
CREATE TABLE IF NOT EXISTS dbproject.migration_history (
    file         text        NOT NULL,
    sha256       text        NOT NULL,
    phase        text        NOT NULL,
    status       text        NOT NULL,
    applied_at   timestamptz NOT NULL DEFAULT now(),
    applied_by   text        NOT NULL DEFAULT current_user,
    environment  text,
    commit_sha   text,
    CONSTRAINT pk_migration_history PRIMARY KEY (file),
    CONSTRAINT ck_migration_history_phase CHECK (phase IN ('pre', 'post')),
    CONSTRAINT ck_migration_history_status CHECK (status IN ('applied', 'baselined'))
);
SQL
}

# Artifacts/migrations.json from the repository files and the target's history (read-only)
status() {
  local applied="$ARTIFACTS_DIR/.migrations-applied"
  : > "$applied"
  if history_exists; then
    psql_target -Atc "SELECT file || '|' || sha256 || '|' || status FROM dbproject.migration_history ORDER BY file" > "$applied"
  fi
  local rc=0
  "$PY" "$BUILD_DIR/lib/dbproject.py" migrations --root "$ROOT_DIR" --dir "$MIG_DIR" --applied "$applied" \
        --out "$MIG_JSON" 2> >(tee -a "$LOG_FILE" >&2) || rc=$?
  rm -f "$applied"
  [[ $rc -eq 0 ]] || die "$EXIT_VALIDATION" "manual migrations rejected (see above)"
  "$PY" - "$MIG_JSON" <<'EOF' >&2
import json, sys
d = json.load(open(sys.argv[1]))
for f in d["files"]:
    print("  %-9s %-4s %s" % (f["status"], f["phase"], f["file"]))
print("  %d pending" % len(d["pending"]))
EOF
}

# pending files of a phase: "file|path|phase|transaction|sha256" per line
pending() {
  "$PY" -c 'import json,sys
for f in json.load(open(sys.argv[1]))["files"]:
    if f["status"] == "pending" and (sys.argv[2] == "all" or f["phase"] == sys.argv[2]):
        print("|".join([f["file"], f["path"], f["phase"], "1" if f["transaction"] else "0", f["sha256"]]))' "$MIG_JSON" "$1"
}

target_empty() {
  local all_list; all_list="'$(echo "$MANAGED_SCHEMAS" | sed "s/ /','/g")'"
  [[ "$(psql_target -Atc "
    SELECT count(*) FROM pg_namespace n
    WHERE n.nspname IN ($all_list)
      AND (EXISTS (SELECT 1 FROM pg_class c WHERE c.relnamespace = n.oid)
        OR EXISTS (SELECT 1 FROM pg_proc p WHERE p.pronamespace = n.oid))")" == 0 ]]
}

record() {  # record <file> <phase> <sha> <status>   (outside a migration: baseline / non-transactional)
  psql_target -v mfile="$1" -v mphase="$2" -v msha="$3" -v mstatus="$4" -v menv="$DEPLOY_ENV" -v mcommit="${GIT_COMMIT:-}" \
    >>"$MIG_LOG" 2>&1 <<'SQL'
INSERT INTO dbproject.migration_history (file, sha256, phase, status, environment, commit_sha)
VALUES (:'mfile', :'msha', :'mphase', :'mstatus', :'menv', NULLIF(:'mcommit', ''))
ON CONFLICT (file) DO NOTHING;
SQL
}

run_one() {  # run_one <file> <path> <phase> <transaction 1|0> <sha>
  local file="$1" path="$ROOT_DIR/$2" phase="$3" tx="$4" sha="$5" t0 wrapper
  info "migration $file ($phase-deployment$( [[ $tx == 1 ]] || echo ', no transaction'))"
  t0=$(date +%s)
  if [[ "$tx" == 1 ]]; then
    wrapper=$(mktemp)
    # lock, skip when another run recorded it meanwhile, run the file, record it - one transaction
    cat > "$wrapper" <<'SQL'
SELECT pg_advisory_xact_lock(:lock_key);
SELECT NOT EXISTS (SELECT 1 FROM dbproject.migration_history WHERE file = :'mfile') AS mtodo \gset
\if :mtodo
\i :mpath
INSERT INTO dbproject.migration_history (file, sha256, phase, status, environment, commit_sha)
VALUES (:'mfile', :'msha', :'mphase', 'applied', :'menv', NULLIF(:'mcommit', ''));
\else
\echo already recorded by another run: skipped
\endif
SQL
    if ! psql_target -1 -v lock_key="$LOCK_KEY" -v mfile="$file" -v mpath="$path" -v msha="$sha" -v mphase="$phase" \
           -v menv="$DEPLOY_ENV" -v mcommit="${GIT_COMMIT:-}" -f "$wrapper" > >(redact >>"$MIG_LOG") 2>&1; then
      rm -f "$wrapper"
      die "$EXIT_ERROR" "migration $file failed and was rolled back (Artifacts/logs/migrate.log)"
    fi
    rm -f "$wrapper"
  else
    psql_target -f "$path" > >(redact >>"$MIG_LOG") 2>&1 \
      || die "$EXIT_ERROR" "migration $file failed (no transaction: re-runnable by design, see Artifacts/logs/migrate.log)"
    record "$file" "$phase" "$sha" applied
  fi
  echo "$file" >> "$ARTIFACTS_DIR/migrations-run.txt"
  info "migration $file done ($(( $(date +%s) - t0 ))s)"
}

case "$MODE" in
  status)
    step "manual migrations: status (env=$DEPLOY_ENV)"
    status ;;
  baseline)
    [[ -n "$ARG" && -f "$MIG_DIR/$ARG" ]] || die "$EXIT_USAGE" "usage: Build/migrate.sh baseline <Schema|Data>/<file>.sql (an existing file)"
    step "manual migrations: baseline up to $ARG"
    ensure_history; status
    base="$(basename "$ARG")"
    while IFS='|' read -r file path phase tx sha; do
      [[ "$(basename "$file")" < "$base" || "$file" == "$ARG" ]] || continue
      record "$file" "$phase" "$sha" baselined; info "baselined $file"
    done < <(pending all) ;;
  run)
    step "manual migrations: $ARG-deployment (env=$DEPLOY_ENV)"
    status
    mapfile -t todo < <(pending "$ARG")
    if ((${#todo[@]} == 0)); then info "no pending $ARG-deployment migration"; exit 0; fi
    ensure_history
    if target_empty; then
      # new database: the bootstrap installs the final schema; nothing to migrate
      while IFS='|' read -r file path phase tx sha; do record "$file" "$phase" "$sha" baselined; info "baselined $file (empty target)"; done < <(pending all)
      exit 0
    fi
    if [[ "$ARG" == pre && "${REQUIRE_PLAN_APPROVAL:-false}" == true && "$RUN_MIGRATIONS" != true ]]; then
      err "pending pre-deployment migration(s): $(printf '%s ' "${todo[@]%%|*}")"
      die "$EXIT_APPROVAL" "review them, then create the deployment with run_migrations=true (RUN_MIGRATIONS=true)"
    fi
    if [[ "$ARG" == pre ]]; then
      # new schemas / privileges first (idempotent), a migration may move objects into a new schema
      [[ -f "$ARTIFACTS_DIR/predeploy.sql" ]] || bash "$BUILD_DIR/build-schema.sh"
      psql_target -1 -f "$ARTIFACTS_DIR/predeploy.sql" > >(redact >>"$MIG_LOG") 2>&1 || die "$EXIT_ERROR" "pre-deployment script failed"
    fi
    for line in "${todo[@]}"; do IFS='|' read -r file path phase tx sha <<<"$line"; run_one "$file" "$path" "$phase" "$tx" "$sha"; done
    if [[ "$ARG" == pre && "${REQUIRE_PLAN_APPROVAL:-false}" == true ]]; then
      date -u +%Y-%m-%dT%H:%M:%SZ > "$ARTIFACTS_DIR/migrations-ran"
      info "pre-deployment migrations ran: this build re-plans; review the new plan digest, then deploy it"
    fi
    status ;;
esac
