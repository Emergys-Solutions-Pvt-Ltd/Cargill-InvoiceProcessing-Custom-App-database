-- =====================================================================
-- latam_v3.usp_field_access_get - field access of a user on an invoice (one row per configured field)
-- Request:  p_app, p_invoice_id, p_user_id, p_screen (default invoice_details)
-- Response: SETOF latam_v3.udt_field_access_result. Candidate rules: active, this screen, role_id NULL or one of the
--           user's roles (latam_v3.ufn_workflow_user_roles; a GP Super User also gets the owning team's role),
--           state_id NULL or the invoice's status, condition NULL or true for the invoice
--           (latam_v3.ufn_field_access_condition_match). Per field the most specific candidate wins:
--           role + status, role, status, neither; within each, more condition keys first, then a role the user
--           holds directly before one a Super User inherits from the owning team, then the lower role precedence. access may be REQUIRED (= editable and must be filled).
--           Every other field of the screen - the catalog (latam_v3.app_field_access_fields) and any field with an active
--           rule - is returned with the screen default (latam_v3.app_field_access_screens; no row = READ_ONLY; GP
--           invoice_details = HIDDEN) and is_default = true, so the caller needs no field list of its own.
--           Fields in neither are not returned (treat as READ_ONLY). The app role Admin is not handled here
--           (the API lets it pass).
-- Errors:   CA404 application / invoice not found
-- =====================================================================
CREATE OR REPLACE FUNCTION latam_v3.usp_field_access_get(p_app text, p_invoice_id uuid, p_user_id uuid, p_screen text DEFAULT 'invoice_details')
RETURNS SETOF latam_v3.udt_field_access_result
LANGUAGE plpgsql
AS $$
DECLARE
    v_app       latam_v3.app_applications := latam_v3.ufn_workflow_app_resolve(p_app);
    v_invoice   jsonb := latam_v3.ufn_workflow_invoice_get(v_app, p_invoice_id);
    v_screen    text := lower(coalesce(nullif(btrim(p_screen), ''), 'invoice_details'));
    v_pcode     text;
    v_pname     text;
    v_team      text;
    v_default   varchar(10);
BEGIN
    v_default := coalesce((SELECT s.default_access FROM latam_v3.app_field_access_screens s
                           WHERE s.application_id = v_app.id AND lower(s.screen) = v_screen), 'READ_ONLY');
    SELECT p.code, p.name INTO v_pcode, v_pname FROM latam_v3.app_processes p WHERE p.id = (v_invoice ->> 'process_id')::uuid;
    SELECT t.name INTO v_team FROM latam_v3.app_teams t WHERE t.id = (v_invoice ->> 'team_id')::uuid;

    RETURN QUERY
    WITH roles AS (
        SELECT r.id, r.precedence, false AS inherited FROM latam_v3.ufn_workflow_user_roles(v_app.id, v_invoice, p_user_id) r
        UNION
        SELECT o.id, su.precedence, true
        FROM latam_v3.ufn_workflow_user_roles(v_app.id, v_invoice, p_user_id) su
        JOIN latam_v3.app_workflow_roles o ON o.application_id = v_app.id AND o.role_kind = 'TEAM' AND o.is_active
                                 AND o.team_id = (v_invoice ->> 'team_id')::uuid
        WHERE su.role_kind = 'SUPER_USER' AND su.inherits_owner_team_rules
    ), role_rank AS (
        SELECT id, min(precedence) AS precedence, bool_and(inherited) AS inherited FROM roles GROUP BY id
    ), state AS (
        SELECT s.id FROM latam_v3.app_workflow_states s
        WHERE s.application_id = v_app.id AND s.kind = 'STATUS' AND s.status_code = v_invoice ->> 'status'
    ), screen_rules AS (
        SELECT f.* FROM latam_v3.app_field_access_rules f
        WHERE f.application_id = v_app.id AND f.is_active AND lower(f.screen) = v_screen
    ), ranked AS (
        SELECT f.field_key, f.access,
               row_number() OVER (PARTITION BY lower(f.field_key)
                                  ORDER BY (f.role_id IS NOT NULL) DESC, (f.state_id IS NOT NULL) DESC,
                                           (SELECT count(*) FROM jsonb_object_keys(coalesce(f.condition, '{}'::jsonb))) DESC,
                                           r.inherited NULLS LAST, r.precedence NULLS LAST, f.id) AS rn
        FROM screen_rules f
        LEFT JOIN role_rank r ON r.id = f.role_id
        WHERE (f.role_id IS NULL OR r.id IS NOT NULL)
          AND (f.state_id IS NULL OR f.state_id IN (SELECT id FROM state))
          AND latam_v3.ufn_field_access_condition_match(f.condition, v_invoice, v_pcode, v_pname, v_team)
    ), winners AS (
        SELECT field_key, access FROM ranked WHERE rn = 1
    ), fields AS (
        SELECT f.field_key FROM screen_rules f
        UNION ALL
        SELECT c.field_key FROM latam_v3.app_field_access_fields c
        WHERE c.application_id = v_app.id AND c.is_active AND lower(c.screen) = v_screen
    ), defaults AS (
        SELECT DISTINCT ON (lower(f.field_key)) f.field_key FROM fields f
        WHERE NOT EXISTS (SELECT 1 FROM winners w WHERE lower(w.field_key) = lower(f.field_key))
        ORDER BY lower(f.field_key), f.field_key
    )
    SELECT w.field_key, w.access, false FROM winners w
    UNION ALL
    SELECT d.field_key, v_default, true FROM defaults d
    ORDER BY 1;
END;
$$;
