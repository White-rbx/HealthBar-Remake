// Offline synthetic SQLite fixture; never connects to Cloudflare or real records.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';

function fixture(t) {
  const db = new DatabaseSync(':memory:');
  t.after(() => db.close());
  db.exec(`CREATE TABLE metadata (subject TEXT PRIMARY KEY, value TEXT);
    CREATE TABLE audit (event TEXT);
    CREATE TRIGGER observe_update AFTER UPDATE ON metadata BEGIN
      INSERT INTO audit VALUES ('update');
    END;`);
  const old = db.prepare(`INSERT INTO metadata VALUES (?,?)
    ON CONFLICT(subject) DO UPDATE SET value=excluded.value`);
  const candidate = db.prepare(`INSERT INTO metadata VALUES (?,?)
    ON CONFLICT(subject) DO UPDATE SET value=excluded.value
    WHERE metadata.value IS NOT excluded.value`);
  const remove = db.prepare('DELETE FROM metadata WHERE subject=?');
  const rows = () => db.prepare('SELECT subject,value FROM metadata ORDER BY subject').all().map(r=>[r.subject,r.value]);
  const updates = () => db.prepare('SELECT COUNT(*) AS n FROM audit').get().n;
  return {old,candidate,remove,rows,updates};
}

test('unchanged metadata skips redundant row updates', t => {
  const f=fixture(t);
  f.old.run('fixture-a','same');
  for(let i=0;i<100;i++) f.old.run('fixture-a','same');
  assert.equal(f.updates(),100);
  for(let i=0;i<100;i++) assert.equal(f.candidate.run('fixture-a','same').changes,0);
  assert.equal(f.updates(),100);
  assert.deepEqual(f.rows(),[['fixture-a','same']]);
});
test('new and changed metadata remain writable', t => {
  const f=fixture(t);
  assert.equal(f.candidate.run('fixture-a','old').changes,1);
  assert.equal(f.candidate.run('fixture-a','new').changes,1);
  assert.equal(f.updates(),1);
  assert.deepEqual(f.rows(),[['fixture-a','new']]);
});
test('null-safe comparison preserves transitions and suppresses identical null', t => {
  const f=fixture(t);
  f.candidate.run('fixture-a',null);
  assert.equal(f.candidate.run('fixture-a',null).changes,0);
  assert.equal(f.candidate.run('fixture-a','new').changes,1);
  assert.equal(f.candidate.run('fixture-a',null).changes,1);
  assert.equal(f.updates(),2);
});
test('explicit deletion remains effective and later authorized insert works', t => {
  const f=fixture(t);
  f.candidate.run('fixture-a','same');
  assert.equal(f.remove.run('fixture-a').changes,1);
  assert.deepEqual(f.rows(),[]);
  assert.equal(f.remove.run('fixture-a').changes,0);
  assert.equal(f.candidate.run('fixture-a','same').changes,1);
  assert.deepEqual(f.rows(),[['fixture-a','same']]);
});
test('changes remain isolated to the selected synthetic subject', t => {
  const f=fixture(t);
  f.candidate.run('fixture-a','one');
  f.candidate.run('fixture-b','two');
  f.candidate.run('fixture-a','three');
  f.remove.run('fixture-a');
  assert.deepEqual(f.rows(),[['fixture-b','two']]);
});
