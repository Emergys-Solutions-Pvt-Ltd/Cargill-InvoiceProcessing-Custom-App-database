-- =====================================================================
-- latam_v3.usp_application_list - active applications (dashboard tiles / menu)
-- Request:  p_codes restricts the list when p_filter_by_codes = true
--           (non-admin users pass their assigned app codes)
-- Response: SETOF latam_v3.udt_application_result
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_application_list(
    p_codes             text[]  DEFAULT '{}',
    p_filter_by_codes   boolean DEFAULT false
)
RETURNS SETOF latam_v3.udt_application_result
LANGUAGE sql
STABLE
AS $$
    SELECT a.code, a.name, a.description
    FROM latam_v3.app_applications a
    WHERE a.is_active
      AND (NOT p_filter_by_codes OR a.code = ANY (p_codes))
    ORDER BY a.id;
$$;
