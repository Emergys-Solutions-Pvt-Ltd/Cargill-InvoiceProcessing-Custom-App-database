-- =====================================================================
-- app_auth.udt_user_preferences_result - RESPONSE type: the UI preferences of a user
-- Returned by: usp_user_preferences_get, usp_user_preferences_update
-- (Re)created by deploy_schema.sql, which drops all usp_/udt_ objects first.
-- =====================================================================
CREATE TYPE app_auth.udt_user_preferences_result AS (
    preferences      jsonb          -- { "language": "en" | "es", "defaultViews": { "<app code>": "<view id>" } }
);
