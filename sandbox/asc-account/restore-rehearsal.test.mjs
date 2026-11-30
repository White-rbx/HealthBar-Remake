// Synthetic offline rehearsal only. No Cloudflare, network, real records or credentials.
// This is not proof of a Production D1 export/import.
import test from 'node:test';
import assert from 'node:assert/strict';
import { DatabaseSync } from 'node:sqlite';
import { createHash } from 'node:crypto';
import { mkdtempSync, readFileSync, writeFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';

const schema = "CREATE TABLE subject (id TEXT PRIMARY KEY, seconds INTEGER NOT NULL CHECK(seconds >= 0));\nCREATE TABLE activity (id INTEGER PRIMARY KEY, subject TEXT NOT NULL REFERENCES subject(id), seconds INTEGER NOT NULL);\nCREATE INDEX activity_subject ON activity(subject);";
const dump = "PRAGMA defer_foreign_keys=ON;\nBEGIN;\n"+schema+"\nINSERT INTO subject VALUES ('fixture-a',0),('fixture-b',32);\nINSERT INTO activity VALUES (1,'fixture-b',32);\nCOMMIT;\n";
const sha = bytes => createHash('sha256').update(bytes).digest('hex');
function snapshot(db) {
  assert.deepEqual(db.prepare('PRAGMA quick_check').all().map(row => Object.values(row)[0]), ['ok']);
  assert.equal(db.prepare('PRAGMA foreign_key_check').all().length, 0);
  return {
    schema: db.prepare("SELECT type,name,tbl_name,sql FROM sqlite_schema WHERE name NOT LIKE 'sqlite_%' ORDER BY type,name").all(),
    subjects: db.prepare('SELECT * FROM subject ORDER BY id').all(),
    activity: db.prepare('SELECT * FROM activity ORDER BY id').all(),
  };
}
function fixture(t) {
  const dir = mkdtempSync(join(tmpdir(), 'asc-restore-fixture-'));
  const file = join(dir, 'synthetic.sql');
  const source = new DatabaseSync(':memory:');
  t.after(() => { source.close(); rmSync(dir,{recursive:true,force:true}); });
  source.exec('PRAGMA foreign_keys=ON;');
  source.exec(dump);
  source.exec('PRAGMA query_only=ON;');
  writeFileSync(file,dump,{mode:0o600});
  return { file, expectedHash:sha(readFileSync(file)), expected:snapshot(source) };
}
function verify(t, f, expectedHash = f.expectedHash) {
  const bytes = readFileSync(f.file);
  assert.equal(sha(bytes), expectedHash, 'archive checksum mismatch');
  const restored = new DatabaseSync(':memory:');
  t.after(() => restored.close());
  restored.exec('PRAGMA foreign_keys=ON;');
  restored.exec(bytes.toString('utf8'));
  assert.deepEqual(snapshot(restored), f.expected, 'restored schema or content mismatch');
}
function replace(f, sql) { writeFileSync(f.file,sql); return sha(readFileSync(f.file)); }

test('synthetic SQL file imports into a separate database and matches source', t => {
  verify(t,fixture(t));
});
test('changed archive fails before import', t => {
  const f=fixture(t); replace(f,dump+'-- changed\n');
  assert.throws(()=>verify(t,f),/checksum mismatch/);
});
test('same row count with changed content fails even with matching archive hash', t => {
  const f=fixture(t); const h=replace(f,dump.replace("'fixture-b',32);\nINSERT INTO activity", "'fixture-b',33);\nINSERT INTO activity"));
  assert.throws(()=>verify(t,f,h),/restored schema or content mismatch/);
});
test('missing index fails even with unchanged rows', t => {
  const f=fixture(t); const h=replace(f,dump.replace('CREATE INDEX activity_subject ON activity(subject);',''));
  assert.throws(()=>verify(t,f,h),/restored schema or content mismatch/);
});
test('orphan activity fails with foreign keys enabled', t => {
  const f=fixture(t); const h=replace(f,dump.replace("(1,'fixture-b',32)","(1,'missing',32)"));
  assert.throws(()=>verify(t,f,h),/FOREIGN KEY constraint failed/);
});
test('malformed archive fails without accepting partial restore', t => {
  const f=fixture(t); const h=replace(f,dump.replace('COMMIT;','INVALID SQL;'));
  assert.throws(()=>verify(t,f,h),/syntax error/);
});
