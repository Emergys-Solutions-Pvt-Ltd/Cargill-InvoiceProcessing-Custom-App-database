-- =====================================================================
-- "LATAM_V2".ufn_app_id - application_master.app_id of an application code ('GP' | 'SJO' | 'ROSPBU');
-- NULL when unknown, inactive or deleted.
-- =====================================================================
CREATE OR REPLACE FUNCTION "LATAM_V2".ufn_app_id(p_app_code text)
RETURNS uuid
LANGUAGE sql
STABLE
AS $$
    SELECT a.app_id FROM "LATAM_V2".application_master a
    WHERE upper(a.app_code) = upper(p_app_code) AND a.is_active AND a.app_deleted_at IS NULL;
$$;
