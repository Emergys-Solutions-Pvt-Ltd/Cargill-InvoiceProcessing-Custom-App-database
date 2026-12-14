-- =====================================================================
-- "LATAM_V2".udt_user_preferences_result - UI preferences of a user: { language, defaultViews }.
-- =====================================================================
DROP TYPE IF EXISTS "LATAM_V2".udt_user_preferences_result CASCADE;
CREATE TYPE "LATAM_V2".udt_user_preferences_result AS (
    preferences jsonb
);
