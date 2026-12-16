#!/usr/bin/env bash
# =====================================================================================================
# grants.sh - runtime privileges for the application's login role (AWS RDS: the API / worker must not
# connect as the deployment role that owns the schemas).
#
#   APP_RUNTIME_ROLE=<role> Build/grants.sh          (run by deploy.sh apply after every deployment)
#
# The role is created once by the DBA (CREATE ROLE ... LOGIN PASSWORD ...); this script never creates
# roles or sets passwords. Every function is SECURITY INVOKER, so the role needs, per managed schema:
# USAGE on the schema, SELECT / INSERT / UPDATE / DELETE on the tables, USAGE / SELECT on the sequences
# and EXECUTE on the functions. Re-granted after every apply (recreated functions lose their grants).
# Tables in a managed schema that this project does not manage (.pgschemaignore) are left alone.
# Empty APP_RUNTIME_ROLE: nothing is granted. One transaction.
# =====================================================================================================
source "$(dirname "${BASH_SOURCE[0]}")/common.sh"

load_environment "${1:-}"
ROLE="${APP_RUNTIME_ROLE:-}"
if [[ -z "$ROLE" ]]; then info "APP_RUNTIME_ROLE not set: no runtime grants"; exit 0; fi
[[ "$ROLE" =~ ^[a-z_][a-z0-9_]*$ ]] || die "$EXIT_USAGE" "APP_RUNTIME_ROLE must be a lower-case role name (got '$ROLE')"
[[ "$ROLE" != "${DB_USER:-}" ]] || die "$EXIT_USAGE" "APP_RUNTIME_ROLE must not be the deployment user"
require_tools psql
check_target_connection
[[ "$(psql_target -Atc "SELECT count(*) FROM pg_roles WHERE rolname = '$ROLE'")" == 1 ]] \
  || die "$EXIT_USAGE" "role $ROLE does not exist on the target: the DBA creates it once (CREATE ROLE $ROLE LOGIN PASSWORD ...)"

ignored=$("$PY" - "$ROOT_DIR/.pgschemaignore" <<'EOF'
import re, sys
try:
    text = open(sys.argv[1], encoding="utf-8").read()
except FileNotFoundError:
    text = ""
print(",".join(re.findall(r'"([A-Za-z_][A-Za-z0-9_]*\.[A-Za-z_][A-Za-z0-9_]*)"', text)))
EOF
)

step "runtime grants for $ROLE on: $MANAGED_SCHEMAS"
psql_target -1 -v role="$ROLE" -v schemas="$MANAGED_SCHEMAS" -v ignored="$ignored" >>"$LOG_DIR/grants.log" 2>&1 <<'SQL' \
  || die "$EXIT_ERROR" "runtime grants failed (Artifacts/logs/grants.log)"
SELECT set_config('dbproject.role', :'role', true), set_config('dbproject.schemas', :'schemas', true),
       set_config('dbproject.ignored', :'ignored', true);
DO $$
DECLARE
    v_role    text := current_setting('dbproject.role');
    v_schema  text;
    r         record;
BEGIN
    FOREACH v_schema IN ARRAY string_to_array(current_setting('dbproject.schemas'), ' ') LOOP
        EXECUTE format('GRANT USAGE ON SCHEMA %I TO %I', v_schema, v_role);
        FOR r IN
            SELECT c.oid::regclass AS rel, c.relkind
            FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
            WHERE n.nspname = v_schema AND c.relkind IN ('r', 'p', 'v', 'm', 'S')
              AND NOT (n.nspname || '.' || c.relname = ANY (string_to_array(current_setting('dbproject.ignored'), ',')))
        LOOP
            IF r.relkind = 'S' THEN
                EXECUTE format('GRANT USAGE, SELECT ON SEQUENCE %s TO %I', r.rel, v_role);
            ELSIF r.relkind IN ('v', 'm') THEN
                EXECUTE format('GRANT SELECT ON %s TO %I', r.rel, v_role);
            ELSE
                EXECUTE format('GRANT SELECT, INSERT, UPDATE, DELETE ON %s TO %I', r.rel, v_role);
            END IF;
        END LOOP;
        EXECUTE format('GRANT EXECUTE ON ALL FUNCTIONS IN SCHEMA %I TO %I', v_schema, v_role);
    END LOOP;
END $$;
SQL
info "runtime grants applied"
