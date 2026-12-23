-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_new_sf_id - a new Salesforce-style Id for rows the app creates: 'APP' + 15 random base-62 characters (18 characters, never clashes with Salesforce ids; user decision 2026-12-22).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_new_sf_id()
RETURNS text LANGUAGE sql VOLATILE AS $$
    SELECT 'APP' || string_agg(substr('0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz', 1 + floor(random() * 62)::int, 1), '')
    FROM generate_series(1, 15)
$$;
