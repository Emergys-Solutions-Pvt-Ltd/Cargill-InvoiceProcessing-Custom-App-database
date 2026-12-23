-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_app_user_sf_id_fill - every app user has an sf_user_id (user decision 2026-12-22, H-OR-DB-018, decision 3), so a Salesforce user
-- lookup the app writes (ufn_lf_user_ref) always holds an 18-character id. Users created in the app get 'APP' + 15 base-62 characters
-- (ufn_lf_new_sf_id; never clashes with a Salesforce user Id, which starts '005'). BEFORE INSERT trigger + a one-time fill of existing users.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_app_user_sf_id_fill()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN
    IF NEW.sf_user_id IS NULL THEN
        NEW.sf_user_id := latam.ufn_lf_new_sf_id();
    END IF;
    RETURN NEW;
END;
$$;
DROP TRIGGER IF EXISTS trg_app_auth_users_sf_id_fill ON latam.app_auth_users;
CREATE TRIGGER trg_app_auth_users_sf_id_fill BEFORE INSERT ON latam.app_auth_users
    FOR EACH ROW EXECUTE FUNCTION latam.ufn_app_user_sf_id_fill();
UPDATE latam.app_auth_users SET sf_user_id = latam.ufn_lf_new_sf_id() WHERE sf_user_id IS NULL;
