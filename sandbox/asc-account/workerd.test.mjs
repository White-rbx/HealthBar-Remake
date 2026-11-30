import test from 'node:test';
import assert from 'node:assert/strict';
import {readFileSync,existsSync} from 'node:fs';
import {createRequire} from 'node:module';
import {join} from 'node:path';
import {fileURLToPath} from 'node:url';

const runtime = process.env.ASC_ACCOUNT_WORKERD_PREFIX;
const root = fileURLToPath(new URL('../../', import.meta.url));
const origin = 'https://arcscriptcenter-account-qa.kogpasan14.workers.dev';

test('Workers runtime: creates accounts through Siteverify, validates assets, and persists session revocation',
 {skip: !runtime && 'Set ASC_ACCOUNT_WORKERD_PREFIX to the directory with the Miniflare installation'}, async () => {
 const require = createRequire(join(runtime, 'package.json'));
 const {Miniflare, Response: MockResponse} = require('miniflare');
 const worker = new Miniflare({
  modules:true,scriptPath:(existsSync(join(root,'sandbox/asc-account/dist/account-passkey-worker.mjs'))
   ?join(root,'sandbox/asc-account/dist/account-passkey-worker.mjs')
   :join(root,'sandbox/asc-account/worker.mjs')),modulesRoot:root,
  compatibilityDate:'2026-08-06',compatibilityFlags:['nodejs_compat'],
  d1Databases:{ACCOUNT_DB:'asc-unified-account-local-workerd'},
  bindings:{ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'legacy-password-qa',ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled',ACCOUNT_TURNSTILE_SITE_KEY:'synthetic_site',ACCOUNT_TURNSTILE_SECRET:'synthetic_secret',ACCOUNT_TOTP_KEY:'ab'.repeat(32)},
  ratelimits:{ACCOUNT_RATE:{namespace_id:'32109',simple:{limit:40,period:60}}},
  outboundService:async request=>{
   const url = new URL(request.url);
   if (url.href === 'https://challenges.cloudflare.com/turnstile/v0/siteverify') {
    const body = await request.json();
    assert.equal(body.secret, 'synthetic_secret');
    if (body.response === 'redirected') return MockResponse.redirect('https://synthetic.invalid');
    return MockResponse.json({success:body.response==='valid',hostname:new URL(origin).hostname,action:'asc_register'});
   }
   assert.equal(url.origin,'https://thumbnails.roblox.com');
   assert.equal(url.searchParams.get('assetIds'),'123');
   return MockResponse.json({data:[{targetId:123,state:'Completed',imageUrl:'https://t0.rbxcdn.com/synthetic'}]});
  },
 });
 try {
  const db = await worker.getD1Database('ACCOUNT_DB');
  const ddl = readFileSync(join(root,'migrations/asc_unified_account_ISOLATED_QA_ONLY.sql'),'utf8');
  const statements = ddl.replace(/^--.*$/gm,'').split(';').map(s=>s.trim()).filter(Boolean);
  await db.batch(statements.map(s=>db.prepare(s)));
  const post = async (route, payload={}, headers={}) => {
   const response = await worker.dispatchFetch(origin+'/api/v1/accounts/'+route,{
    method:'POST',headers:{'Content-Type':'application/json',...headers},body:JSON.stringify(payload),
   });
   return {status:response.status,body:await response.json(),cookie:response.headers.get('Set-Cookie')?.split(';')[0]};
  };
  const page = await worker.dispatchFetch(origin+'/');
  assert.equal(page.status,200);
  assert.match(await page.text(),/data-action="asc_register"/);
  const browser = {Origin:origin};
  const password = 'Synthetic runtime password 123';
  const registration = {username:'workerd_qa',password,confirmation:password,presence:true};
  const register = turnstile => post('register',{...registration,turnstile},browser);
  assert.equal((await register('invalid')).status,400);
  assert.equal((await register('redirected')).status,503);
  assert.equal((await register('valid')).status,200);
  const login = await post('login',{username:registration.username,password},browser);
  assert.equal(login.status,200);
  const web = {...browser,Cookie:login.cookie};
  assert.equal((await post('profile',{nickname:'Synthetic QA',image:'123',banner:null,color:'#112233'},web)).status,200);
  const pair = await post('pair/start');
  assert.equal(pair.status,200);
  assert.equal((await post('pair/approve',{code:pair.body.code,confirm:true},web)).status,200);
  const loader = await post('pair/poll',{secret:pair.body.secret});
  assert.equal(loader.status,200);
  const auth = {Authorization:'Bearer '+loader.body.session};
  assert.equal((await post('heartbeat',{},auth)).body.account.nickname,'Synthetic QA');
  assert.equal((await post('history',{},auth)).body.notices.length,0);
  assert.equal((await post('logout',{},auth)).status,200);
  assert.equal((await post('session',{},auth)).status,401);
  assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_account_sessions WHERE revoked_at IS NOT NULL').first()).n,1);
 } finally {
  await worker.dispose();
 }
});

test('local D1 reports write suppression and preserves consent and rollup atomicity', {
 skip: !runtime && 'Set ASC_ACCOUNT_WORKERD_PREFIX to the directory with the Miniflare installation',
}, async t => {
 const {Miniflare}=createRequire(join(runtime,'package.json'))('miniflare');
 const worker=new Miniflare({
  modules:true,script:'export default { fetch: () => new Response(null, { status: 204 }) };',
  compatibilityDate:'2026-08-06',d1Databases:{QA_DB:'asc-local-metadata-rollup-fixture'},
 });
 t.after(()=>worker.dispose());
 const db=await worker.getD1Database('QA_DB');
 const run=sql=>db.prepare(sql).run();
 await db.batch([
  db.prepare('CREATE TABLE asc_public_leaderboard_ids (actor_hash TEXT PRIMARY KEY, masked_user_id TEXT NOT NULL)'),
  db.prepare('CREATE TABLE asc_public_leaderboard_avatars (actor_hash TEXT PRIMARY KEY, avatar_url TEXT NOT NULL)'),
  db.prepare('CREATE TABLE fixture_consent (actor_hash TEXT PRIMARY KEY, revision INTEGER NOT NULL, opted_in INTEGER NOT NULL)'),
 ]);
 await run("INSERT INTO fixture_consent VALUES ('fixture-a',1,1),('fixture-b',1,1)");
 const metadata=[
  ['asc_public_leaderboard_ids','masked_user_id'],
  ['asc_public_leaderboard_avatars','avatar_url'],
 ];
 function writer([table,column], guarded) {
  const base=`INSERT INTO ${table}(actor_hash,${column})`;
  const values=guarded?`SELECT ?1,?2 WHERE EXISTS(
   SELECT 1 FROM fixture_consent WHERE actor_hash=?1 AND revision=?3 AND opted_in=1
  )`:'VALUES(?,?)';
  const equalGuard=guarded?` WHERE ${table}.${column} IS NOT excluded.${column}`:'';
  return db.prepare(`${base} ${values} ON CONFLICT(actor_hash) DO UPDATE SET ${column}=excluded.${column}${equalGuard}`);
 }
 function writes(results) {
  return results.reduce((sum,result)=>{
   assert.ok(Number.isInteger(result.meta?.rows_written),'D1 rows_written is present');
   return sum+result.meta.rows_written;
  },0);
 }
 const row=(table,actor)=>db.prepare(`SELECT * FROM ${table} WHERE actor_hash=?`).bind(actor).first();

 await t.test('unchanged metadata writes zero rows including primary-key indexes',async t=>{
  for(const entry of metadata){
   const original=writer(entry,false),candidate=writer(entry,true);
   assert.ok(writes([await candidate.bind('fixture-a','initial',1).run()])>0);
   const baseline=await db.batch(Array.from({length:10},()=>original.bind('fixture-a','initial')));
   const optimized=await Promise.all(Array.from({length:10},()=>candidate.bind('fixture-a','initial',1).run()));
   const before=writes(baseline),after=writes(optimized);
   assert.ok(before>0);
   assert.equal(after,0);
   assert.equal(optimized.every(r=>r.meta.changes===0),true);
   assert.ok(writes([await candidate.bind('fixture-a','changed',1).run()])>0);
   assert.equal((await row(entry[0],'fixture-a'))[entry[1]],'changed');
   t.diagnostic(`${entry[0]}: 10 identical attempts, rows_written ${before} → ${after}`);
  }
 });

 await t.test('concurrent revocation and stale consent revisions cannot restore metadata',async()=>{
  const candidates=metadata.map(entry=>writer(entry,true));
  await Promise.all(candidates.map(stmt=>stmt.bind('fixture-b','other-actor',1).run()));
  const racing=()=>db.batch(candidates.map(stmt=>stmt.bind('fixture-a','racing',1)));
  const revoke=()=>db.batch([
   db.prepare("UPDATE fixture_consent SET opted_in=0,revision=2 WHERE actor_hash='fixture-a'"),
   ...metadata.map(([table])=>db.prepare(`DELETE FROM ${table} WHERE actor_hash='fixture-a'`)),
  ]);
  await Promise.all([racing(),revoke(),racing()]);
  assert.equal(writes(await racing()),0);
  await run("UPDATE fixture_consent SET opted_in=1,revision=3 WHERE actor_hash='fixture-a'");
  assert.equal(writes(await racing()),0);
  for(const [table,column] of metadata){
   assert.equal(await row(table,'fixture-a'),null);
   assert.equal((await row(table,'fixture-b'))[column],'other-actor');
  }
  assert.ok(writes(await db.batch(candidates.map(stmt=>stmt.bind('fixture-a','new-consent',3))))>0);
  assert.equal(writes(await racing()),0);
  for(const [table,column] of metadata)assert.equal((await row(table,'fixture-a'))[column],'new-consent');
 });

 await t.test('a failed yearly credit rolls back lifetime and daily credits in the same batch',async()=>{
  const totals=['fixture_lifetime','fixture_daily','fixture_yearly'];
  await db.batch(totals.map(table=>db.prepare(`CREATE TABLE ${table} (seconds INTEGER NOT NULL CHECK(seconds>=0))`)));
  await db.batch(totals.map(table=>db.prepare(`INSERT INTO ${table} VALUES(100)`)));
  const credit=yearly=>db.batch([
   db.prepare('UPDATE fixture_lifetime SET seconds=seconds+30'),
   db.prepare('UPDATE fixture_daily SET seconds=seconds+30'),
   db.prepare('UPDATE fixture_yearly SET seconds=?').bind(yearly),
  ]);
  const read=()=>Promise.all(totals.map(table=>db.prepare(`SELECT seconds FROM ${table}`).first('seconds')));
  await assert.rejects(credit(-1),/CHECK constraint failed/i);
  assert.deepEqual(await read(),[100,100,100]);
  assert.equal(writes(await credit(130)),3);
  assert.deepEqual(await read(),[130,130,130]);
 });
});
