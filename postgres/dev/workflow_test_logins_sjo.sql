-- =====================================================================
-- Password sign-in for the SJO workflow test users (wft.sjo.*@example.test) - LOCAL DEV ONLY (H-OR-DB-007, 2026-12-14).
-- NEVER run against Supabase / the deployed database: refuses a non-local server, like workflow_test_data.sql.
-- Gives every SJO test user the SAME password as the seeded demo logins (backend README), by copying the bcrypt hash of
-- the seeded demo user sjo.user@cargill.com at run time: no password or hash is stored in this file.
-- Sets auth_provider LOCAL (password users), nothing else: roles, teams, apps, field access and SSO are untouched.
-- Idempotent. Included by workflow_test_data.sql; can also run on its own:
--   psql -h localhost -U postgres -d cargill_dev -v ON_ERROR_STOP=1 -f postgres/dev/workflow_test_logins_sjo.sql
-- =====================================================================
DO $$
DECLARE
    v_hash  text := (SELECT password_hash FROM latam_v3.app_auth_users WHERE lower(email) = 'sjo.user@cargill.com' AND auth_provider = 'LOCAL');
    v_rows  integer;
BEGIN
    IF coalesce(host(inet_server_addr()), 'local') NOT IN ('127.0.0.1', '::1', 'local') THEN
        RAISE EXCEPTION 'workflow_test_logins_sjo.sql is for a LOCAL database only (server %).', inet_server_addr();
    END IF;
    IF v_hash IS NULL THEN
        RAISE NOTICE 'Seeded demo user sjo.user@cargill.com (LOCAL, with password) not found: SJO test logins not set.';
        RETURN;
    END IF;
    UPDATE latam_v3.app_auth_users
       SET auth_provider = 'LOCAL', password_hash = v_hash, updated_at = now()
     WHERE email LIKE 'wft.sjo.%@example.test'
       AND (auth_provider <> 'LOCAL' OR password_hash IS DISTINCT FROM v_hash);
    GET DIAGNOSTICS v_rows = ROW_COUNT;
    RAISE NOTICE 'SJO test logins: % user(s) updated.', v_rows;
END $$;
