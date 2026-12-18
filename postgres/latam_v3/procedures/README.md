# procedures

Empty today: every `usp_*` object in schema latam_v3 is a FUNCTION (returns rows or values, is called with `SELECT`, and runs in the caller's transaction).

- Write a PROCEDURE (`CALL`, PostgreSQL 11+) only for batch work that must COMMIT / ROLLBACK in chunks (archiving, bulk data fixes). A procedure cannot return a result set, so anything the backend reads stays a function.
- One object per file, file name = object name. Do not use the `usp_` prefix for procedures; suggested prefix `prc_` (final prefix to agree with Ashish).
- If one is added: include it in `../../deploy_schema.sql` after the functions, with a `DROP PROCEDURE IF EXISTS` like the function drops.
