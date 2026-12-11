-- =====================================================================
-- app.usp_application_process_list - processes (GP) / invoice types (SJO, ROSPBU) used by an application
-- Request:  p_app, p_include_inactive (default false)
-- Response: SETOF app.udt_application_process_result (id = app.processes.id, code, name; parent_id / color NULL;
--           is_active = process and link both active, H-BE-DB-001)
-- Errors:   CA404 application not found
-- =====================================================================
CREATE OR REPLACE FUNCTION app.usp_application_process_list(p_app text, p_include_inactive boolean DEFAULT false)
RETURNS SETOF app.udt_application_process_result
LANGUAGE sql
STABLE
AS $$
    SELECT p.id, p.code::varchar(30), p.name::varchar(150), NULL::uuid, NULL::varchar(20), (ap.is_active AND p.is_active)
    FROM app.application_processes ap
    JOIN app.processes p ON p.id = ap.process_id
    WHERE ap.application_id = (app.ufn_workflow_app_resolve(p_app)).id
      AND (coalesce(p_include_inactive, false) OR (ap.is_active AND p.is_active))
    ORDER BY ap.sort_order, p.name;
$$;
