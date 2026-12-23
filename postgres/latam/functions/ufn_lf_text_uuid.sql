-- latam: HAND-WRITTEN
-- =====================================================================
-- latam.ufn_lf_text_uuid - a stable uuid made from a Salesforce Id (md5 with the RFC 4122 version-5 and variant bits set, so it passes
-- strict uuid checks such as zod z.uuid(); B2 finding H-BE-DB-004), for app result columns that are uuid (CCPP / PO / coding line / vendor ids).
-- =====================================================================
CREATE OR REPLACE FUNCTION latam.ufn_lf_text_uuid(p text)
RETURNS uuid LANGUAGE sql IMMUTABLE STRICT AS $$
    SELECT (substr(h, 1, 12) || '5' || substr(h, 14, 3)
            || substr('89ab', (('x' || substr(h, 17, 1))::bit(4)::int % 4) + 1, 1) || substr(h, 18))::uuid
    FROM (SELECT md5(p) AS h) x
$$;
