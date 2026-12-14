-- =====================================================================
-- "LATAM_V2".ufn_user_default_views_encode - defaultViews jsonb { "<module slug>": "<view uuid>" } ->
-- application_user.preferred_view text '<GP>,<SJO>,<ROSPBU>' (uuids as 32 hex digits; see ufn_user_preferences).
-- NULL when no module has a view. Keys must already be validated (unknown slugs are ignored).
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_user_default_views_encode(p_views jsonb)
RETURNS varchar(100)
LANGUAGE sql
IMMUTABLE
AS $$
    SELECT nullif(string_agg(coalesce(replace(lower(p_views ->> "LATAM_V2".ufn_module_slug(c.app_code)), '-', ''), ''),
                             ',' ORDER BY c.pos), ',,')::varchar(100)
    FROM (VALUES (1, 'GP'), (2, 'SJO'), (3, 'ROSPBU')) AS c(pos, app_code)
    WHERE jsonb_typeof(p_views) = 'object';
$$;
