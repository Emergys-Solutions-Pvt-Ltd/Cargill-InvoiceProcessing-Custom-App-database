#!/usr/bin/env node
// Deploys postgres/deploy_latam_v2.sql through node-postgres (no psql needed): follows its \ir includes,
// runs every file in ONE transaction, stops at the first error and rolls everything back.
//   node postgres/tools/deploy-latam-v2.cjs            deploy (COMMIT)
//   node postgres/tools/deploy-latam-v2.cjs --dry-run  run everything, then ROLLBACK (compile check)
//   ... --only=gp/                                     run only files whose path contains the text
//   ... --before=latam_v2/migrations/<file>.sql      run that file first, in the same transaction (a schema change
//                                                     and the functions that need it commit together or not at all)
//   ... --exclude=/views/                              skip files whose path contains the text
//   ... --no-body-check                                create functions without checking their SQL against the current
//                                                     tables (check_function_bodies = off, as pg_dump does). Use only
//                                                     after a full --dry-run has compiled every body.
// Connection: DB_HOST / DB_PORT / DB_NAME / DB_USER / DB_PASSWORD / DB_SSL, read from the environment or from
// ../Cargill-InvoiceProcessing-Custom-App-backend/.env (pg and dotenv come from that repo's node_modules).
const path = require('path');
const fs = require('fs');
const POSTGRES = path.resolve(__dirname, '..');
const BACKEND = path.resolve(POSTGRES, '..', '..', 'Cargill-InvoiceProcessing-Custom-App-backend');
const req = require('module').createRequire(path.join(BACKEND, 'package.json'));
req('dotenv').config({ path: path.join(BACKEND, '.env'), quiet: true });
const { Client } = req('pg');

const dryRun = process.argv.includes('--dry-run');
const only = (process.argv.find((a) => a.startsWith('--only=')) || '').slice(7);
const before = (process.argv.find((a) => a.startsWith('--before=')) || '').slice(9);
const exclude = (process.argv.find((a) => a.startsWith('--exclude=')) || '').slice(10);
const noBodyCheck = process.argv.includes('--no-body-check');

const collect = (file, out = []) => {
  for (const line of fs.readFileSync(file, 'utf8').split(/\r?\n/)) {
    const m = line.match(/^\\ir\s+(.+?)\s*$/);
    if (!m) continue;
    const target = path.resolve(path.dirname(file), m[1]);
    if (/[\\/]_deploy[^\\/]*\.sql$/.test(target)) collect(target, out);
    else out.push(target);
  }
  return out;
};

(async () => {
  const files = collect(path.join(POSTGRES, 'deploy_latam_v2.sql'))
    .filter((f) => !only || f.replace(/\\/g, '/').includes(only));
  if (exclude) files.splice(0, files.length, ...files.filter((f) => !f.replace(/\\/g, '/').includes(exclude)));
  if (before) files.unshift(path.resolve(POSTGRES, before));
  const ssl = (process.env.DB_SSL || '').toLowerCase() === 'disable' ? false : { rejectUnauthorized: false };
  const c = new Client({ host: process.env.DB_HOST, port: +(process.env.DB_PORT || 5432), database: process.env.DB_NAME,
    user: process.env.DB_USER, password: process.env.DB_PASSWORD, ssl });
  await c.connect();
  await c.query("SET client_min_messages = warning");
  await c.query('BEGIN');
  if (noBodyCheck) await c.query('SET LOCAL check_function_bodies = off');
  let current = '';
  try {
    for (const f of files) {
      current = path.relative(POSTGRES, f);
      await c.query(fs.readFileSync(f, 'utf8'));
      console.log('ok  ', current);
    }
    await c.query(dryRun ? 'ROLLBACK' : 'COMMIT');
    console.log(`${dryRun ? 'DRY RUN (rolled back)' : 'DEPLOYED'}: ${files.length} files`);
  } catch (e) {
    await c.query('ROLLBACK').catch(() => undefined);
    console.error(`FAILED in ${current}: ${e.message}${e.position ? ` (at char ${e.position})` : ''}`);
    process.exitCode = 1;
  } finally {
    await c.end();
  }
})();
