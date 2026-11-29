import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync} from 'node:fs';
import {DatabaseSync} from 'node:sqlite';
import {reconcileAggregate} from './legacy-aggregate-review.mjs';

const read=path=>readFileSync(new URL(path,import.meta.url),'utf8');
const manifest=()=>JSON.parse(read('../../docs/asc-legacy-reconciliation-aggregate-20261129.json'));

test('audited counts remain provisional and include the complete current roster',()=>{
 const summary=reconcileAggregate(manifest());
 assert.equal(summary.population.provisionalCandidates,935);
 assert.equal(summary.population.currentOutsideTop50,883);
 assert.equal(summary.population.withoutParticipationEvidence,37);
 assert.equal(summary.population.currentZeroTime,136);
 assert.equal(summary.usage.uncoveredLifetimeSeconds,241);
 assert.equal(summary.confirmedEligible,null);
 assert.equal(summary.acceptedForImport,false);
 assert.equal(summary.rowsWritten,0);
});

test('aggregate dry run rejects any private column, missing audit metadata, invalid approval or inconsistent counts',()=>{
 for(const mutate of [
  m=>{m.checks.population.result.actor_hash='sensitive-fixture';},
  m=>{m.checks.population.rows_written=1;},
  m=>{m.checks.history.changed_db=true;},
  m=>{m.approval.cutoffUtc='2026-11-29T00:00:00Z';},
  m=>{m.checks.population.result.history_unknown=0;},
  m=>{m.checks.totals.result.missing_daily_seconds=0;},
  m=>{m.checks.dates.result.first_day='2026-11-31';},
 ]){
  const m=manifest();
  mutate(m);
  assert.throws(()=>reconcileAggregate(m));
 }
});

test('saved SQL produces only aggregate fields from synthetic, read-only input',t=>{
 const db=new DatabaseSync(':memory:');
 t.after(()=>db.close());
 db.exec(`
  CREATE TABLE asc_usage_subjects(actor_hash TEXT PRIMARY KEY,leaderboard_consent INTEGER,total_seconds INTEGER,username TEXT,display_name TEXT,
   first_seen_unix INTEGER,last_seen_unix INTEGER);
  CREATE TABLE asc_public_leaderboard_ids(actor_hash TEXT PRIMARY KEY);
  CREATE TABLE asc_public_leaderboard_avatars(actor_hash TEXT PRIMARY KEY);
  CREATE TABLE asc_usage_days(actor_hash TEXT,day TEXT,seconds INTEGER);
  CREATE TABLE asc_usage_years(actor_hash TEXT,year TEXT,seconds INTEGER);
  CREATE TABLE asc_usage_live_sessions(actor_hash TEXT);
  INSERT INTO asc_usage_subjects VALUES ('alpha',1,0,'fixture','fixture',1,2),('beta',0,31,NULL,NULL,1,2),('gamma',0,9,NULL,NULL,1,2);
  INSERT INTO asc_public_leaderboard_ids VALUES ('alpha'),('beta');
  INSERT INTO asc_usage_days VALUES ('alpha','2026-11-09',0),('beta','2026-11-09',0),('gamma','2026-11-10',9);
  INSERT INTO asc_usage_years VALUES ('alpha','2026',0),('beta','2026',0),('gamma','2026',9);
  PRAGMA query_only=ON;
 `);
 const sql=read('../../docs/asc-legacy-reconciliation-readonly.sql').replace(/^--.*$/gm,'').split(';').filter(s=>s.trim());
 const current=manifest();
 assert.equal(sql.length,Object.keys(current.checks).length);
 for(const [i,key] of Object.keys(current.checks).entries())current.checks[key].result=db.prepare(sql[i]).get();
 const report=reconcileAggregate(current);
 assert.equal(report.population.provisionalCandidates,2);
 assert.equal(report.population.currentZeroTime,1);
 assert.equal(report.population.withoutParticipationEvidence,1);
 assert.equal(report.usage.uncoveredLifetimeSeconds,31);
 assert.doesNotMatch(JSON.stringify(report),/alpha|beta|gamma|actor_hash/);
});
