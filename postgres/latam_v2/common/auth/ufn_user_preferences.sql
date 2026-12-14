-- =====================================================================
-- "LATAM_V2".ufn_user_preferences - the old preferences jsonb rebuilt from application_user columns:
--   { "language": preferred_language, "defaultViews": { "<module slug>": "<view uuid>", ... } }
-- preferred_view (varchar(100)) holds the default invoice-list view per module, positional:
--   '<GP view>,<SJO view>,<ROSPBU view>' - each a uuid as 32 hex digits without hyphens, or empty.
--   (3 x 32 + 2 = 98 characters: the only form of 3 view ids that fits in varchar(100).)
-- Keys missing / empty are left out, so a user with no preferences gets {} (as before).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_preferences(p_language text, p_view text)
RETURNS jsonb
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT jsonb_strip_nulls(jsonb_build_object('language', nullif(btrim(p_language), '')))
        || coalesce((
               SELECT CASE WHEN count(*) > 0 THEN jsonb_build_object('defaultViews', jsonb_object_agg(s.slug, s.view_id)) END
               FROM (
                   SELECT "LATAM_V2".ufn_module_slug(c.app_code) AS slug,
                          split_part(p_view, ',', c.pos)::uuid::text AS view_id
                   FROM (VALUES (1, 'GP'), (2, 'SJO'), (3, 'ROSPBU')) AS c(pos, app_code)
                   WHERE split_part(coalesce(p_view, ''), ',', c.pos) ~* '^[0-9a-f]{32}$'
               ) s
           ), '{}'::jsonb);
$$;
