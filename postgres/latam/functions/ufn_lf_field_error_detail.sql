-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_field_error_code - English field error reason -> {code, params} for translation (catalog: shared/database mapping/FIELD-ERROR-CODES.md).
-- latam.ufn_lf_field_error_detail - the CA400 DETAIL of a field error: {"fieldErrors": {f: reason}, "fieldErrorCodes": {f: {code, params}}}
-- (same keys; fieldErrors unchanged). User 2026-12-22 (O2 chat, H-OR-DB-019): "Translate them too". Unknown text -> code 'other'.
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_field_error_code(p_reason text)
RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$
    SELECT CASE
        WHEN p_reason ~ '^Too long \(max [0-9]+ characters\)$'
            THEN jsonb_build_object('code', 'too_long', 'params', jsonb_build_object('max', substring(p_reason from '([0-9]+)')::int))
        ELSE jsonb_build_object('code', CASE p_reason
            WHEN 'Cannot be saved here'                    THEN 'not_allowed'
            WHEN 'Not available for you on this invoice'   THEN 'hidden'
            WHEN 'Read-only for you on this invoice'       THEN 'read_only'
            WHEN 'Required'                                THEN 'required'
            WHEN 'Cannot be empty'                         THEN 'empty'
            WHEN 'Invalid value'                           THEN 'invalid_value'
            WHEN 'Cannot be negative'                      THEN 'negative'
            WHEN 'Process does not exist or is inactive'   THEN 'unknown_process'
            WHEN 'Country does not exist or is inactive'   THEN 'unknown_country'
            WHEN 'BU does not exist or is inactive'        THEN 'unknown_bu'
            WHEN 'ERP does not exist or is inactive'       THEN 'unknown_erp'
            WHEN 'City does not exist'                     THEN 'unknown_city'
            WHEN 'User does not exist or is not active'    THEN 'unknown_user'
            WHEN 'No vendor with this CUIT'                THEN 'unknown_cuit'
            ELSE 'other' END, 'params', '{}'::jsonb)
    END
$$;

CREATE OR REPLACE FUNCTION latam.ufn_lf_field_error_detail(p_err jsonb)
RETURNS jsonb LANGUAGE sql IMMUTABLE AS $$
    SELECT jsonb_build_object('fieldErrors', p_err,
                              'fieldErrorCodes', coalesce((SELECT jsonb_object_agg(e.key, latam.ufn_lf_field_error_code(e.value))
                                                           FROM jsonb_each_text(p_err) e), '{}'::jsonb))
$$;
