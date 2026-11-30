// Synthetic SQLite rehearsal of schema observed read-only on 2026-11-30.
// No Cloudflare connection, real records, or deployed code changes.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';

for (const [table, column] of [
  ['asc_public_leaderboard_ids', 'masked_user_id'],
  ['asc_public_leaderboard_avatars', 'avatar_url'],
]) {
  function fixture(t) {
    const db = new DatabaseSync(':memory:');
    t.after(() => db.close());
    db.exec(`CREATE TABLE ${table} (actor_hash TEXT PRIMARY KEY, ${column} TEXT NOT NULL)`);
    const sql = `INSERT INTO ${table}(actor_hash,${column}) VALUES(?,?) ON CONFLICT(actor_hash) DO UPDATE SET ${column}=excluded.${column}`;
    return {
      db, old:db.prepare(sql), next:db.prepare(sql+` WHERE ${table}.${column} IS NOT excluded.${column}`),
      remove:db.prepare(`DELETE FROM ${table} WHERE actor_hash=?`),
      rows:()=>db.prepare(`SELECT actor_hash,${column} AS value FROM ${table} ORDER BY actor_hash`).all().map(r=>[r.actor_hash,r.value]),
    };
  }
  test(`${table}: identical values suppress 100 logical updates`, t=>{
    const f=fixture(t);
    f.old.run('fixture-a','one');
    let original=0, candidate=0;
    for(let i=0;i<100;i++) original+=f.old.run('fixture-a','one').changes;
    for(let i=0;i<100;i++) candidate+=f.next.run('fixture-a','one').changes;
    assert.equal(original,100); assert.equal(candidate,0);
    assert.deepEqual(f.rows(),[['fixture-a','one']]);
  });
  test(`${table}: insert, changed value, deletion and isolation`, t=>{
    const f=fixture(t);
    assert.equal(f.next.run('fixture-a','one').changes,1);
    assert.equal(f.next.run('fixture-a','two').changes,1);
    assert.equal(f.next.run('fixture-b','other').changes,1);
    assert.equal(f.remove.run('fixture-a').changes,1);
    assert.deepEqual(f.rows(),[['fixture-b','other']]);
    assert.equal(f.remove.run('fixture-a').changes,0);
    assert.equal(f.db.prepare('PRAGMA quick_check').get().quick_check,'ok');
  });
  test(`${table}: NOT NULL remains enforced`, t=>{
    const f=fixture(t);
    f.next.run('fixture-a','one');
    assert.throws(()=>f.next.run('fixture-a',null),/NOT NULL constraint failed/);
    assert.deepEqual(f.rows(),[['fixture-a','one']]);
  });
}
