import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createAccountWorker} from './worker.mjs';
import {legacyPreview,migrateLegacy,planLegacy,readLegacyAction} from './legacy-account.mjs';
import {legacyRobloxLink,robloxLinkAvailable} from './legacy-roblox-link.mjs';
import {executeSecurityAction,cancelDeletion,purgeExpiredAccounts} from './account-security.mjs';
import {projectCompactCard} from './leaderboard-visibility-candidate.mjs';
import {refreshOwnAchievements} from './achievements-storage-candidate.mjs';
import {OIDC} from '../stage16-81-roblox-oidc-sandbox.mjs';

const endDay=21000,cutoff=endDay*86400,now=cutoff+3600,origin='https://staging.invalid';
const env={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled',
 ASC_ACCOUNT_SECURITY:'isolated-qa-enabled',ASC_ACCOUNT_LEGACY:'isolated-qa-enabled',
 ASC_LEGACY_CUTOFF_UTC:String(cutoff),ASC_LEGACY_ROBLOX_PROVIDER:'approved-staging',
 ASC_ROBLOX_OAUTH_CLIENT_ID:'1234567890000',ASC_ROBLOX_OAUTH_CLIENT_SECRET:'only-a-synthetic-secret',
 ACCOUNT_RATE:{limit:async()=>({success:true})},ACCOUNT_TOTP_KEY:'a'.repeat(64),
 ACCOUNT_TURNSTILE_SITE_KEY:'fixture_site',ACCOUNT_TURNSTILE_SECRET:'fixture'};
const revision='a'.repeat(64);
const approved={participation:'historical_leaderboard',status:'normal',usageSeconds:4800,days:[endDay-3,endDay-2,endDay-1],
 awards:[{id:'usage_first_hour',at:cutoff-120}],
 cases:[{id:'fixture-case-1',source:'feedback',kind:'feedback',status:'approved',reason:'Synthetic historical Feedback',
  appeal:null,publicNote:'Accepted',createdAt:cutoff-120}]};
function fixture(t){
 const sql=new DatabaseSync(':memory:');
 t.after(()=>sql.close());
 sql.exec('PRAGMA foreign_keys=ON');
 const names=['unified_account','passkey','passkey_recovery','passkey_backup','passkey_account_actions',
  'eslogin_gateway_budget','achievements','achievement_activity','leaderboard_visibility','profile_bio_draft',
  'profile_review','profile_review_actions','shared_profiles','account_security','trusted_devices','legacy_account'];
 for(const name of [...names,'legacy_account'])
  sql.exec(readFileSync(new URL('../../migrations/asc_'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 function results(query,args){
  const statement=sql.prepare(query);
  return statement.columns().length?{results:statement.all(...args)}:statement.run(...args);
 }
 const db={
  prepare(query){return {bind(...args){return {
   first:async()=>results(query,args).results?.[0]||null,
   all:async()=>results(query,args),run:async()=>results(query,args),execute:()=>results(query,args),
  };}};},
  async batch(ops){
   sql.exec('BEGIN IMMEDIATE');
   try{const value=ops.map(op=>op.execute());sql.exec('COMMIT');return value;}
   catch(error){sql.exec('ROLLBACK');throw error;}
  },
 };
 function account(id){
  sql.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?, 'fixture','Fixture',?)")
   .run(id,id,now-20);
  sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)")
   .run(id+'-web',id,id+'-digest',now-10,now+600);
  sql.prepare("INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,created_at) VALUES(?,?,'fixture',?)")
   .run(id+'-passkey',id,now-10);
  return {id,epoch:0,session_id:id+'-web'};
 }
 function snapshot(subject,record=approved,rev=revision){
  sql.prepare('INSERT INTO asc_account_legacy_snapshots VALUES(?,?,?,?,?,?,?)')
   .run(subject,rev,cutoff,cutoff-100000,'synthetic-reviewed',1,JSON.stringify(record));
 }
 function link(account,subject){
  sql.prepare("INSERT INTO asc_account_verified_links VALUES('roblox_oidc',?,?,?)").run(subject,account.id,now);
 }
 return {db,sql,account,snapshot,link};
}

test('official Roblox link binds fresh passkey context and consumes one signed OIDC callback',async t=>{
 const {db,sql,account,snapshot}=fixture(t);
 const owner=account('owner'),other=account('other'),stale=account('stale');
 snapshot('12345',{...approved,status:'restricted_mode'});
 const current={...env,ACCOUNT_DB:db};
 assert.equal(robloxLinkAvailable({...current,ASC_LEGACY_ROBLOX_PROVIDER:''}),false);
 const route=createAccountWorker({origin,clock:()=>now});
 const invalid=new Request(origin+'/oauth/roblox/callback?state=fixture&code=fixture');
 assert.equal((await route.fetch(invalid,{...current,ASC_LEGACY_ROBLOX_PROVIDER:''})).status,404);
 assert.equal((await route.fetch(new Request(origin+'/api/v1/accounts/legacy/preview',{
  method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}',
 }),current)).status,401);
 assert.equal(readLegacyAction({action:'link_roblox',consent:true,userId:'12345'},current),null);
 assert.equal(readLegacyAction({action:'link_roblox',consent:false},current),null);
 let nonce,exchanges=0;
 const key=await crypto.subtle.generateKey({name:'ECDSA',namedCurve:'P-256'},true,['sign','verify']);
 const jwk=await crypto.subtle.exportKey('jwk',key.publicKey);
 const b64=x=>Buffer.from(x).toString('base64url');
 const fetcher=async(url,options)=>{
  assert.equal(options.redirect,'error');
  if(url===OIDC.jwks)return Response.json({keys:[{...jwk,kid:'fixture-key',alg:'ES256'}]});
  assert.equal(url,OIDC.token);
  assert.equal(options.body.get('grant_type'),'authorization_code');
  assert.equal(options.body.get('redirect_uri'),origin+'/oauth/roblox/callback');
  assert.match(options.body.get('code_verifier'),/^[A-Za-z0-9_-]{43}$/);
  exchanges++;
  const claims={iss:OIDC.issuer,aud:env.ASC_ROBLOX_OAUTH_CLIENT_ID,sub:'12345',nonce,iat:now,exp:now+60};
  const raw=b64(JSON.stringify({kid:'fixture-key',alg:'ES256'}))+'.'+b64(JSON.stringify(claims));
  const signature=await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,Buffer.from(raw));
  return Response.json({id_token:raw+'.'+b64(signature),access_token:'discard-fixture'});
 };
 const adapter=()=>legacyRobloxLink({env:current,origin,clock:()=>now,fetcher});
 const begin=async a=>{
  const data=await adapter().start(a,a.epoch,a.id+'-passkey');
  const url=new URL(data.authorizationUrl);
  assert.equal(url.searchParams.get('scope'),'openid');
  assert.equal(url.searchParams.get('code_challenge_method'),'S256');
  nonce=url.searchParams.get('nonce');
  const callback=new URL(origin+'/oauth/roblox/callback');
  callback.search=new URLSearchParams({state:url.searchParams.get('state'),code:'fixture-code'});
  return new Request(callback,{headers:{Cookie:data.flowCookie.split(';')[0]}});
 };
 let request=await begin(stale);
 sql.prepare('UPDATE asc_account_sessions SET revoked_at=? WHERE id=?').run(now,stale.session_id);
 await assert.rejects(adapter().callback(request),/unavailable/);
 await assert.rejects(adapter().start(owner,0,'other-passkey'),/unavailable/);
 request=await begin(owner);
 assert.match(await adapter().callback(request),/Max-Age=0/);
 assert.equal(sql.prepare('SELECT account_id FROM asc_account_verified_links WHERE subject=?').get('12345').account_id,owner.id);
 assert.equal(sql.prepare('SELECT status FROM asc_accounts WHERE id=?').get(owner.id).status,'restricted_mode');
 assert.equal(sql.prepare('SELECT revoked_at FROM asc_account_sessions WHERE id=?').get(owner.session_id).revoked_at,now);
 await assert.rejects(adapter().callback(request),/transaction invalid/);
 const bad=await begin(other);
 await assert.rejects(adapter().callback(new Request(bad.url)),/transaction invalid/);
 const duplicate=await begin(other);
 await assert.rejects(adapter().callback(duplicate),/unavailable/);
 assert.equal(exchanges,3);
 assert.match(JSON.stringify(sql.prepare('SELECT * FROM asc_account_legacy_oauth').all()),/^\[\]$/);
});

test('dry-run separates missing records and imports only reviewed fixtures, once, with overlap reconciliation',async t=>{
 const {db,sql,account,snapshot,link}=fixture(t);
 const owner=account('owner'),other=account('other'),excluded=account('test-account');
 snapshot('11');link(owner,'11');link(other,'22');
 snapshot('44',{...approved,usageSeconds:0},'4'.repeat(64));link(excluded,'44');
 sql.prepare("INSERT INTO asc_account_legacy_exclusions VALUES('44')").run();
 assert.equal((await legacyPreview(db,excluded,now,env,true)).state,'no_records');
 sql.prepare('UPDATE asc_accounts SET created_at=? WHERE id=?').run(cutoff-100,owner.id);
 assert.equal((await legacyPreview(db,owner,now,{...env,ASC_LEGACY_CUTOFF_UTC:''},true)).state,'unavailable');
 assert.equal((await legacyPreview(db,other,now,env,true)).state,'no_records');
 sql.prepare("INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since,last_day,streak_days,usage_seconds) VALUES(?,0,?,?,1,6000)").run(owner.id,now,endDay);
 sql.prepare("INSERT INTO asc_account_achievements VALUES(?,'feedback_first_sent',?)").run(owner.id,now);
 const prev=await legacyPreview(db,owner,now,env,true);
 assert.equal(prev.state,'ready');
 assert.deepEqual(prev.preview,{usageAfter:6000,currentStreak:4,activityDays:3,earnedAwards:1,cases:1,status:'normal'});
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_legacy_migrations').get().n,0);
 const apply=(a,proof=a.id+'-passkey',rev=revision)=>migrateLegacy(db,a,{epoch:a.epoch},proof,now,env,rev);
 // A disabled migration cannot mutate data even when invoked directly by an internal caller.
 assert.equal(await migrateLegacy(db,owner,{epoch:owner.epoch},'owner-passkey',now,{...env,ASC_ACCOUNT_LEGACY:''},revision),null);
 assert.equal(await migrateLegacy(db,owner,{epoch:owner.epoch},null,now,env,revision),null);
 assert.equal(await migrateLegacy(db,owner,{epoch:owner.epoch+1},'owner-passkey',now,env,revision),null);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_legacy_migrations').get().n,0);
 assert.equal(await apply(other),null);
 assert.equal(await apply(owner,'other-passkey'),null);
 assert.equal(await apply(owner,'owner-passkey','e'.repeat(64)),null);
 // A previous import of this source ID must abort the complete transaction.
 sql.prepare("INSERT INTO asc_account_cases(id,account_id,kind,reason,created_at,legacy_source,legacy_id) VALUES('conflict',?,'feedback','fixture',?,'reviewed_legacy','feedback:fixture-case-1')").run(other.id,now);
 await assert.rejects(apply(owner));
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_legacy_migrations').get().n,0);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_achievements').get().n,1);
 sql.prepare("DELETE FROM asc_account_cases WHERE id='conflict'").run();
 const attempts=await Promise.all(Array.from({length:5},()=>apply(owner)));
 assert.equal(attempts.filter(Boolean).length,1);
 const receipt=sql.prepare('SELECT usage_after,streak_after,days_json FROM asc_account_legacy_migrations').get();
 assert.deepEqual({...receipt},{usage_after:6000,streak_after:4,days_json:JSON.stringify(approved.days)});
 assert.equal((await legacyPreview(db,owner,now,env,true)).state,'already_migrated');
 assert.equal(await apply(owner),null);
 const earned=await refreshOwnAchievements(db,{...owner,scope:'web'},now,true);
 assert.deepEqual(earned.map(a=>a.id).sort(),['feedback_first_sent','special_legacy_account','usage_first_hour']);
 const awards=earned.map(a=>({achievement_id:a.id}));
 const card={nickname:'Fixture',status:'normal',listed:1,appearance:1,badges:1};
 assert.ok(projectCompactCard(card,awards).achievements.some(a=>a.id==='special_legacy_account'));
 assert.deepEqual(projectCompactCard({...card,badges:0},awards).achievements,[]);
 assert.equal(projectCompactCard({...card,listed:0},awards),null);
 assert.equal(sql.prepare('SELECT opted_in FROM asc_account_achievement_activity WHERE account_id=?').get(owner.id).opted_in,0);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_cases WHERE account_id=?').get(owner.id).n,1);
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
 assert.equal(sql.prepare('PRAGMA quick_check').get().quick_check,'ok');
});

test('unverifiable or post-cutoff inputs stay separate; permanent deletion removes copied history',async t=>{
 const {db,sql,account,snapshot,link}=fixture(t);
 const owner=account('owner');link(owner,'33');
 const run=payload=>planLegacy({payload:JSON.stringify(payload),revision,first_participation_at:cutoff-10},
  {status:'normal',usage_seconds:20},cutoff,now);
 assert.equal(run({...approved,days:[endDay]}),null);
 assert.equal(run({...approved,awards:[{id:'special_legacy_account',at:cutoff-1}]}),null);
 assert.equal(run({...approved,usageSeconds:'self-reported'}),null);
 assert.equal(run({...approved,usageSeconds:null,days:[]}).usageAfter,20);
 assert.equal(run({...approved,participation:'feedback_only'}),null);
 assert.equal(planLegacy({payload:JSON.stringify(approved),revision,first_participation_at:cutoff-10},
  {status:'normal',usage_seconds:20,account_created_at:cutoff},cutoff,now).usageAfter,4820);
 assert.equal(run({...approved,usageSeconds:null,days:[endDay-3,endDay-2]}).currentStreak,0);
 snapshot('33',{...approved,usageSeconds:null,days:[],status:'banned'});
 const changed=await migrateLegacy(db,owner,{epoch:0},'owner-passkey',now,env,revision);
 assert.equal(changed.signedOut,true);
 assert.equal(sql.prepare('SELECT status FROM asc_accounts').get().status,'banned');
 const next={...owner,epoch:1,session_id:'delete-session'};
 sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)")
  .run(next.session_id,owner.id,'delete-digest',now,now+300);
 const flow={epoch:1,payload:JSON.stringify({action:'delete_account'})};
 const pending=await executeSecurityAction(db,next,flow,'owner-passkey',now);
 assert.equal(pending.signedOut,true);
 assert.equal(await legacyPreview(db,next,now,env,true),null);
 assert.equal(await cancelDeletion(db,{account_id:owner.id,epoch:2},'owner-passkey',now+1),true);
 assert.equal(sql.prepare('SELECT status FROM asc_accounts').get().status,'banned');
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_legacy_migrations').get().n,1);
 const purgeSession='purge-session';
 sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)")
  .run(purgeSession,owner.id,'purge-digest',now,now+300);
 await executeSecurityAction(db,{...owner,session_id:purgeSession},{...flow,epoch:3},'owner-passkey',now+2);
 await purgeExpiredAccounts(db,'secret'.repeat(8),now+2592002);
 for(const table of ['asc_accounts','asc_account_legacy_migrations','asc_account_legacy_snapshots','asc_account_cases','asc_account_verified_links','asc_account_achievements'])
  assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM '+table).get().n,0,table);
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
});

test('approved verification badge and expired or revoked sessions cannot authorize a legacy claim',async t=>{
 const {db,sql,account,snapshot,link}=fixture(t);
 sql.exec(readFileSync(new URL('../../migrations/asc_verified_account_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const badgeOnly=account('badge-only'),stale=account('stale-claim');
 snapshot('51');
 sql.prepare(`INSERT INTO asc_verification_requests(account_id,id,submission_hash,roblox_user_id,
  roblox_username,support,status,created_at,updated_at,actor_id,last_action)
  VALUES(?,'badge-fixture','synthetic','51','Fixture','','approved',?,?,?,'approve')`).run(badgeOnly.id,now,now,'fixture-founder');
 const claim=a=>migrateLegacy(db,a,{epoch:a.epoch},a.id+'-passkey',now,env,revision);
 assert.equal(await claim(badgeOnly),null);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_verified_links').get().n,0);
 link(stale,'51');
 sql.prepare('UPDATE asc_account_sessions SET expires_at=? WHERE id=?').run(now,stale.session_id);
 assert.equal(await claim(stale),null);
 sql.prepare('UPDATE asc_account_sessions SET expires_at=?,revoked_at=? WHERE id=?').run(now+300,now,stale.session_id);
 assert.equal(await claim(stale),null);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_legacy_migrations').get().n,0);
 assert.equal(sql.prepare('SELECT COUNT(*) AS n FROM asc_account_achievements').get().n,0);
});

test('a reviewed historical participant outside Top 50 can migrate zero recorded seconds',async t=>{
 const {db,sql,account,snapshot,link}=fixture(t);
 const owner=account('zero-time-participant');
 snapshot('62',{...approved,rank:62,usageSeconds:0,days:[],awards:[],cases:[]});
 link(owner,'62');
 const result=await migrateLegacy(db,owner,{epoch:owner.epoch},owner.id+'-passkey',now,env,revision);
 assert.ok(result);
 const receipt=sql.prepare('SELECT usage_after FROM asc_account_legacy_migrations WHERE account_id=?').get(owner.id);
 assert.equal(receipt.usage_after,0);
 const awards=await refreshOwnAchievements(db,{...owner,scope:'web'},now,true);
 assert.deepEqual(awards.map(a=>a.id),['special_legacy_account']);
});
