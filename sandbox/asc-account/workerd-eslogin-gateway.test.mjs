import test from 'node:test';
import assert from 'node:assert/strict';
import {createHash} from 'node:crypto';
import {readFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import {fileURLToPath} from 'node:url';
import {join} from 'node:path';
import {EDGE_QA_ORIGIN as website} from './eslogin-independent-edge-qa.mjs';

const root=fileURLToPath(new URL('../../',import.meta.url));
const gateway='https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev';
const runtime=process.env.ASC_ACCOUNT_WORKERD_PREFIX;
const path='/api/v1/accounts/';
const fixedTime=()=>Math.floor(Date.now()/1000);
const requireRuntime=()=>createRequire(join(runtime,'package.json'));

test('workerd: real website approval, independent D1 gateway, replay, expiry and capacity',
 {skip:!runtime && 'requires Miniflare', timeout:45000},async t=>{
 const {Miniflare}=requireRuntime()('miniflare');
 const worker=(name,bundle,bindings,d1Databases,ratelimits)=>({
  name,modules:true,scriptPath:join(root,'sandbox/asc-account/dist',bundle),
  compatibilityDate:'2026-08-06',compatibilityFlags:['nodejs_compat'],bindings,d1Databases,ratelimits,
 });
 const isolatedId='asc-gateway-workerd-isolated';
 const enabled={ASC_PAIR_GATEWAY_MODE:'isolated-qa',ASC_PAIR_GATEWAY_LAUNCH_STATE:'explicit-test-enabled'};
 const fixtureProof='de'.repeat(32);
 const bundle='eslogin-pairing-edge-qa.mjs';
 const rate={PAIR_RATE:{namespace_id:'71128',simple:{limit:30,period:60}}};
 const mf=new Miniflare({workers:[
  worker('website','eslogin-edge-qa.mjs',{
   ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',
   ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled',ACCOUNT_TOTP_KEY:'ab'.repeat(32),
   ACCOUNT_TURNSTILE_SITE_KEY:'fixture_site',ACCOUNT_TURNSTILE_SECRET:'fixture',
  },{ACCOUNT_DB:isolatedId},{ACCOUNT_RATE:{namespace_id:'20261125',simple:{limit:40,period:60}}}),
  worker('gateway',bundle,{...enabled,ASC_PAIR_ACHIEVEMENT_ACTIVITY:'isolated-qa-enabled',PAIR_ACTIVITY_PROOF:fixtureProof,
   ASC_PAIR_LEGACY_AWARD:'isolated-qa-enabled',
   ASC_PAIR_OWNER_PROGRESS:'isolated-qa-enabled'},{PAIR_DB:isolatedId},rate),
  worker('locked',bundle,{...enabled,ASC_PAIR_GATEWAY_LAUNCH_STATE:'locked'},{PAIR_DB:isolatedId},rate),

 ]});
 t.after(()=>mf.dispose());

 const db=await mf.getD1Database('PAIR_DB','gateway');
 for(const name of ['asc_unified_account','asc_eslogin_gateway_budget','asc_achievements','asc_achievement_activity']){
  const sql=readFileSync(join(root,'migrations',name+'_ISOLATED_QA_ONLY.sql'),'utf8');
  await db.batch(sql.replace(/^--.*$/gm,'').split(';').map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 }
 const legacySQL=readFileSync(join(root,'migrations','asc_legacy_account_ISOLATED_QA_ONLY.sql'),'utf8');
 const legacyTables=legacySQL.split('-- asc-statement')[0].replace(/^--.*$/gm,'');
 await db.batch(legacyTables.split(';').map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 const entry=await mf.getWorker('gateway');
 const locked=await mf.getWorker('locked');
 const web={fetch:(url,init)=>mf.dispatchFetch(url,init)};
 const post=(target,origin,route,body={},headers={})=>target.fetch(origin+path+route,{
  method:'POST',headers:{'content-type':'application/json',...headers},body:JSON.stringify(body),
 });
 for(const op of ['pair/start','pair/poll','session','heartbeat','logout']){
  assert.equal((await post(locked,gateway,op)).status,503,op);
 }
 for(const op of ['pair/approve','passkey/login/options','register','history','appeal','admin']){
  assert.equal((await post(entry,gateway,op)).status,404,op);
 }
 const clock=fixedTime(),webToken='f'.repeat(64);
 const webHash=createHash('sha256').update(webToken).digest('hex');
 await db.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES('synthetic','synthetic_gateway','unused','Synthetic',?)").bind(clock).run();
 await db.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES('browser','synthetic',?,'web',?,?)").bind(webHash,clock,clock+600).run();
 const started=await post(entry,gateway,'pair/start');
 assert.equal(started.status,200);
 const {secret,code}=await started.json();
 const pending=await post(entry,gateway,'pair/poll',{secret});
 assert.equal((await pending.json()).state,'pending');
 const approved=await post(web,website,'pair/approve',{code,confirm:true},{Origin:website,Cookie:'__Host-ascqa='+webToken});
 assert.equal(approved.status,200, await approved.text());
 const attempts=await Promise.all([post(entry,gateway,'pair/poll',{secret}),post(entry,gateway,'pair/poll',{secret})]);
 assert.deepEqual(attempts.map(r=>r.status).sort(),[200,410]);
 const session=(await attempts.find(r=>r.ok).json()).session;
 const bearer={Authorization:'Bearer '+session};
 const checked=await post(entry,gateway,'session',{},bearer);
 assert.equal(checked.status,200);
 assert.deepEqual((await checked.json()).account,{id:'synthetic',nickname:'Synthetic',status:'normal',image:null,banner:null,bannerColor:'#102757'});
 assert.equal((await post(web,website,'history',{},bearer)).status,401);
 await db.prepare("UPDATE asc_accounts SET profile_image='123',banner_image='456',banner_color='#445566' WHERE id='synthetic'").run();
 const heartbeat=await post(entry,gateway,'heartbeat',{},bearer);
 assert.equal(heartbeat.status,200);
 assert.deepEqual((await heartbeat.json()).account,{id:'synthetic',nickname:'Synthetic',status:'normal',image:'123',banner:'456',bannerColor:'#445566'});
 await db.prepare("INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since) VALUES('synthetic',1,?)").bind(clock).run();
 const observed=()=>db.prepare('SELECT COUNT(*) AS n FROM asc_account_achievement_heartbeat').first();
 const activityHeaders={...bearer,'X-ASC-Activity-Sequence':'1'};
 assert.equal((await post(entry,gateway,'heartbeat',{},activityHeaders)).status,200);
 assert.equal((await observed()).n,0);
 const proven={...activityHeaders,'X-ASC-Activity-Proof':fixtureProof};
 const heartbeats=await Promise.all([post(entry,gateway,'heartbeat',{},proven),post(entry,gateway,'heartbeat',{},proven)]);
 assert.ok(heartbeats.every(r=>r.status===200));
 assert.equal((await observed()).n,1);
 assert.deepEqual(await db.prepare('SELECT achievement_id FROM asc_account_achievements').first(),{achievement_id:'streak_beginner'});
 await db.prepare("UPDATE asc_account_achievement_activity SET usage_seconds=3670 WHERE account_id='synthetic'").run();
 const progressHeaders={...bearer,'X-ASC-Owner-Progress':'1'};
 const ownerSnapshot=await post(entry,gateway,'heartbeat',{},progressHeaders);
 assert.deepEqual((await ownerSnapshot.json()).account.progress,{
  usageSeconds:3670,streakDays:1,achievements:[{category:'Daily Streak',label:'Beginner'}],
 });
 await db.batch([
  db.prepare("INSERT INTO asc_account_legacy_snapshots VALUES('12345','fixture',?,?,'fixture',1,'{}')").bind(clock,clock-1),
  db.prepare(`INSERT INTO asc_account_legacy_migrations
   (account_id,subject,revision,cutoff,source_ref,imported_at,days_json,usage_floor,previous_usage,usage_after,usage_merge,streak_after,claim)
   VALUES('synthetic','12345','fixture',?,'fixture',?,'[]',0,3670,3670,'overlap_floor',1,'fixture')`).bind(clock,clock),
 ]);
 const withLegacy=await post(entry,gateway,'heartbeat',{},progressHeaders);
 assert.ok((await withLegacy.json()).account.progress.achievements.some(a=>a.label==='Legacy Account'&&a.category==='Special'));
 const noBearer=await post(entry,gateway,'heartbeat',{}, {'X-ASC-Owner-Progress':'1'});
 assert.equal(noBearer.status,401);
 assert.equal((await post(entry,gateway,'heartbeat',{}, {'X-ASC-Owner-Progress':'1',Authorization:'Bearer '+webToken})).status,401);
 assert.equal((await observed()).n,1,'reading owner progress must not submit a new observation');
 assert.equal((await post(entry,gateway,'heartbeat',{usageSeconds:999999},progressHeaders)).status,400);
 assert.equal((await post(entry,gateway,'achievements/activity',{},proven)).status,404);
 assert.equal((await post(entry,gateway,'profile/preview',{image:'123',banner:null},bearer)).status,404);
 await db.prepare("UPDATE asc_accounts SET status='restricted_mode'").run();
 const restricted=await post(entry,gateway,'session',{},bearer);
 assert.equal((await restricted.json()).account.status,'restricted_mode');
 assert.equal((await post(entry,gateway,'logout',{},bearer)).status,200);
 assert.equal((await post(entry,gateway,'session',{},bearer)).status,401);
 assert.equal((await post(entry,gateway,'heartbeat',{},progressHeaders)).status,401);

 const expired=await post(entry,gateway,'pair/start');
 const expiring=await expired.json();
 await db.prepare('UPDATE asc_account_pairings SET expires_at=0 WHERE code=?').bind(expiring.code).run();
 assert.equal((await post(entry,gateway,'pair/poll',{secret:expiring.secret})).status,410);

 await db.prepare("DELETE FROM asc_qa_pair_gateway_budget WHERE op='pair/start'").run();
 const burst=await Promise.all(Array.from({length:22},()=>post(entry,gateway,'pair/start')));
 assert.equal(burst.filter(r=>r.status===200).length,20);
 assert.equal(burst.filter(r=>r.status===429).length,2);
 assert.equal((await db.prepare("SELECT minute_count FROM asc_qa_pair_gateway_budget WHERE op='pair/start'").first()).minute_count,20);
});
