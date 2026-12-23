-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_invoice_audit_record - writes latam.app_invoice_audit_log for a change made through vw_<app>_invoices (same rules as the old
-- ufn_invoice_audit_trigger: Created / Deleted / Updated with the changed fields; bookkeeping columns ignored; no row when nothing changed).
-- Actor: the session setting app.user_id, else created_by (INSERT) / updated_by when it changed (UPDATE).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_invoice_audit_record(p_app text, p_op text, p_old jsonb, p_new jsonb)
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
    v_setting text := nullif(current_setting('app.user_id', true), '');
    v_actor   uuid := latam.ufn_lf_try_uuid(v_setting);
    v_skip    text[] := ARRAY['updated_at', 'updated_by', 'created_at', 'created_by', 'row_version', 'sf_id'];
    v_changes jsonb;
BEGIN
    IF p_op = 'INSERT' THEN
        INSERT INTO latam.app_invoice_audit_log (app_schema, invoice_id, invoice_code, action, changes, actor_user_id)
        VALUES (p_app, (p_new ->> 'id')::uuid, p_new ->> 'invoice_code', 'Created', NULL, coalesce(v_actor, (p_new ->> 'created_by')::uuid));
        RETURN;
    END IF;
    IF p_op = 'DELETE' THEN
        INSERT INTO latam.app_invoice_audit_log (app_schema, invoice_id, invoice_code, action, changes, actor_user_id)
        VALUES (p_app, (p_old ->> 'id')::uuid, p_old ->> 'invoice_code', 'Deleted', NULL, v_actor);
        RETURN;
    END IF;
    SELECT jsonb_agg(jsonb_build_object(
               'field',    n.key,
               'oldValue', latam.ufn_invoice_audit_label(n.key, (p_old - v_skip) ->> n.key),
               'newValue', latam.ufn_invoice_audit_label(n.key, n.value #>> '{}'))
           ORDER BY n.key)
      INTO v_changes
      FROM jsonb_each(p_new - v_skip) n
     WHERE n.value IS DISTINCT FROM (p_old - v_skip) -> n.key;
    IF v_changes IS NULL THEN
        RETURN;
    END IF;
    IF v_actor IS NULL AND (p_new ->> 'updated_by') IS DISTINCT FROM (p_old ->> 'updated_by') THEN
        v_actor := (p_new ->> 'updated_by')::uuid;
    END IF;
    INSERT INTO latam.app_invoice_audit_log (app_schema, invoice_id, invoice_code, action, changes, actor_user_id)
    VALUES (p_app, (p_new ->> 'id')::uuid, p_new ->> 'invoice_code', 'Updated', v_changes, v_actor);
END;
$$;
