import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {createAccountWorker} from './worker.mjs';
import {sha} from './security.mjs';
import {
 checkVerificationProfile, followupVerification, ownVerification, parseVerificationReview, parseVerificationSubmission,
 purgeVerification, reviewVerification, submitVerification, verificationQueue, verifiedAccountEnabled,
} from './verified-account.mjs';

const origin='https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev';
const now=1795950000;
const day=86400;
const founderId='00000000-0000-4000-8000-000000000001';
const token='a'.repeat(64);
const env={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',
 ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled', ASC_ACCOUNT_SECURITY:'isolated-qa-enabled',
 ASC_VERIFIED_ACCOUNT:'protected-isolated-qa-enabled',ASC_VERIFIED_FOUNDER_ID:founderId,
 ACCOUNT_TOTP_KEY:token,ACCOUNT_TURNSTILE_SECRET:'fixture-secret',ACCOUNT_TURNSTILE_SITE_KEY:'fixture_site',
 ACCOUNT_RATE:{limit:async()=>({success:true})},
};

function fixture(t){
 const sql=new DatabaseSync(':memory:');
 t.after(()=>sql.close());
 sql.exec('PRAGMA foreign_keys=ON');
 for(const name of ['unified_account','passkey','passkey_recovery','passkey_backup','passkey_account_actions',
  'eslogin_gateway_budget','achievements','achievement_activity','leaderboard_visibility','profile_bio_draft',
  'profile_review','profile_review_actions','shared_profiles','account_security','trusted_devices','verified_account']){
  sql.exec(readFileSync(new URL('../../migrations/asc_'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={
  prepare(query){return {bind(...args){
   if(query.includes('?1')){
    const bindings=Object.fromEntries(args.map((arg,i)=>['?'+(i+1),arg]));
    args=[bindings];
   }
   const run=()=>{
    const stmt=sql.prepare(query);
    return stmt.columns().length?{results:stmt.all(...args)}:stmt.run(...args);
   };
   return {execute:run,first:async()=>run().results?.[0]||null,run:async()=>run(),all:async()=>run()};
  }};},
  async batch(ops){
   sql.exec('BEGIN IMMEDIATE');
   try{const results=ops.map(op=>op.execute());sql.exec('COMMIT');return results;}
   catch(error){sql.exec('ROLLBACK');throw error;}
  },
 };
 function makeAccount(accountId=crypto.randomUUID(),scope='web',sessionDigest=accountId){
  sql.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,'synthetic','Fixture',?)").run(accountId,accountId,now);
  sql.prepare('INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,?,?,?)')
   .run(accountId+'-session',accountId,sessionDigest,scope,now,now+200*day);
  sql.prepare("INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,created_at) VALUES(?,?,'fixture',?)")
   .run(accountId+'-key',accountId,now);
  return {id:accountId,epoch:0,session_id:accountId+'-session',status:'normal'};
 }
 const founder=makeAccount(founderId);
 const count=table=>sql.prepare('SELECT count(*) AS n FROM '+table).get().n;
 const review=(member,input,decision,revision=1,at=now,extra={},actor=founder,key=actor.id+'-key')=>{
  const req=parseVerificationReview({action:'verification_review',id:input.id,arcId:member.id,decision,revision,
   message:'Synthetic review',...(decision==='approve'?{evidenceReviewed:true}:{}),...extra});
  assert.ok(req);
  return reviewVerification(db,actor,{epoch:0},key,at,env,req);
 };
 return {db,sql,makeAccount,founder,count,review};
}
function submission(overrides={}){
 return parseVerificationSubmission({id:crypto.randomUUID(),robloxUserId:'12345',robloxUsername:'LegacyQA',support:'Synthetic evidence',...overrides});
}

test('requires the protected Edge, isolated Passkey mode and a configured Founder',()=>{
 assert.equal(verifiedAccountEnabled(env,origin),true);
 assert.equal(verifiedAccountEnabled(env,'https://ordinary.example'),false);
 assert.equal(verifiedAccountEnabled({...env,ASC_VERIFIED_FOUNDER_ID:''},origin),false);
 assert.equal(verifiedAccountEnabled({...env,ASC_ACCOUNT_MODE:'production'},origin),false);
 assert.equal(submission({arcId:founderId}),null);
 assert.equal(submission({robloxUserId:'9999999999999999'}),null);
 assert.equal(submission({support:'a'.repeat(1001)}),null);
 assert.equal(parseVerificationReview({action:'verification_review',decision:'constructor'}),null);
});

test('concurrent requests admit one active request and retries retain the original result',async t=>{
 const {db,makeAccount,count}=fixture(t);
 const account=makeAccount(),first=submission(),second=submission();
 const results=await Promise.all([submitVerification(db,account,first,now,env),submitVerification(db,account,second,now,env)]);
 assert.equal(results.filter(r=>r.state==='pending').length,1);
 assert.equal(results.filter(r=>r.code==='verification_active').length,1);
 const winner=results[0].id?first:second;
 assert.deepEqual(await submitVerification(db,account,winner,now,env),{id:winner.id,state:'pending'});
 assert.equal((await submitVerification(db,account,{...winner,support:'Edited'},now,env)).code,'verification_key_conflict');
 assert.equal(count('asc_verification_requests'),1);
 assert.equal(count('asc_verification_history'),1);
});

test('fresh Founder review governs approval, revocation, concurrent changes and audit',async t=>{
 const {db,makeAccount,founder,review,count}=fixture(t);
 const member=makeAccount(),other=makeAccount(),input=submission(),otherRequest=submission();
 await submitVerification(db,member,input,now,env);
 await submitVerification(db,other,otherRequest,now,env);
 assert.equal(await review(member,input,'approve',1,now,{},other),false);
 assert.equal(await review(member,input,'approve',1,now,{},founder,member.id+'-key'),false);
 assert.equal(await verificationQueue(db,member,now,env,{}),null);
 const reviews=await Promise.all([review(member,input,'approve'),review(member,input,'approve')]);
 assert.deepEqual(reviews.sort(),[false,true]);
 assert.equal(await review(other,otherRequest,'approve'),false);
 assert.equal((await ownVerification(db,member,now)).verified,true);
 assert.equal((await ownVerification(db,other,now)).verified,false);
 assert.equal((await submitVerification(db,member,submission(),now,env)).code,'verification_active');
 assert.equal(await review(member,input,'revoke',2),true);
 assert.equal((await ownVerification(db,member,now)).verified,false);
 assert.equal(await review(other,otherRequest,'approve'),true);
 assert.equal(count('asc_verification_history'),5);
});

test('Founder review checks account change, session scope, expiry and current credential',async t=>{
 const {db,sql,makeAccount,founder,review}=fixture(t);
 const member=makeAccount(),loader=makeAccount(crypto.randomUUID(),'loader'),input=submission();
 assert.equal((await submitVerification(db,loader,submission(),now,env)).code,'forbidden');
 await submitVerification(db,member,input,now,env);
 sql.prepare("UPDATE asc_accounts SET epoch=1 WHERE id=?").run(founder.id);
 assert.equal(await review(member,input,'approve'),false);
 sql.prepare("UPDATE asc_accounts SET epoch=0 WHERE id=?").run(founder.id);
 sql.prepare("UPDATE asc_account_sessions SET expires_at=? WHERE id=?").run(now,founder.session_id);
 assert.equal(await review(member,input,'approve'),false);
});

test('additional information stays account-scoped and rejects stale revisions',async t=>{
 const {db,makeAccount,review,founder}=fixture(t);
 const member=makeAccount(),other=makeAccount(),input=submission();
 await submitVerification(db,member,input,now,env);
 assert.equal(await review(member,input,'review'),true);
 assert.equal(await review(member,input,'more_info',2),true);
 const response={id:input.id,revision:3,message:'Synthetic followup'};
 assert.equal(await followupVerification(db,other,now,response),false);
 assert.equal(await followupVerification(db,member,now,response),true);
 assert.equal(await followupVerification(db,member,now,response),false);
 const queue=await verificationQueue(db,founder,now,env,{arcId:member.id,status:'reviewing'});
 assert.equal(queue.requests[0].status,'reviewing');
 assert.equal(queue.events.some(event=>event.action==='followup'&&event.message===response.message),true);
});

test('durable cooldowns, rolling account quota, global quota and separate abuse restrictions',async t=>{
 const {db,makeAccount,founder,review,sql}=fixture(t);
 const member=makeAccount(),other=makeAccount(),input=submission();
 await submitVerification(db,member,input,now,env);
 assert.equal(await review(member,input,'deny'),true);
 assert.deepEqual(await submitVerification(db,member,submission(),now+601,env),
  {status:429,code:'verification_cooldown',retryAfter:day-601});
 assert.equal(await review(member,input,'restrict',2,now+10,{duration:604800}),true);
 assert.equal((await submitVerification(db,member,submission(),now+day,env)).retryAfter,6*day+10);
 assert.equal(await review(member,input,'lift_restriction',3,now+day),true);
 assert.equal((await submitVerification(db,member,submission(),now+day+1,env)).state,'pending');
 assert.equal((await submitVerification(db,other,submission(),now+day+1,{...env,ASC_VERIFICATION_GLOBAL_DAILY:'1'})).retryAfter,day);
 assert.equal((await verificationQueue(db,founder,now+day+1,env,{})).spamBlockedToday,2);
 const rolling=makeAccount();
 for(let i=0;i<3;i++){
  const req=submission({robloxUserId:String(444+i)});
  const time=now+2*day+i*601;
  assert.equal((await submitVerification(db,rolling,req,time,env)).state,'pending');
  assert.equal(await review(rolling,req,'approve',1,time),true);
  assert.equal(await review(rolling,req,'revoke',2,time),true);
 }
 assert.equal((await submitVerification(db,rolling,submission(),now+2*day+3*601,env)).retryAfter,day-3*601);
 assert.equal(sql.prepare('SELECT status FROM asc_accounts WHERE id=?').get(rolling.id).status,'normal');
 await purgeVerification(db,now+185*day);
 assert.equal(sql.prepare('SELECT count(*) AS n FROM asc_verification_requests WHERE status IN (\'revoked\',\'denied\')').get().n,0);
 assert.equal(sql.prepare('SELECT count(*) AS n FROM asc_verification_blocked').get().n,0);
});

test('legacy source and public consistency are visible only to the Founder and confer no grant',async t=>{
 const {db,sql,makeAccount,founder}=fixture(t);
 const member=makeAccount(),input=submission();
 await submitVerification(db,member,input,now,env);
 sql.prepare('INSERT INTO asc_verification_legacy_evidence VALUES(?,?,?,1)').run(input.userId,input.username,'Reviewed QA fixture');
 const payload={arcId:member.id,id:input.id};
 const fetcher=async (url,options)=>{
  assert.equal(url,'https://users.roblox.com/v1/users');
  assert.deepEqual(JSON.parse(options.body).userIds,[12345]);
  assert.equal(options.redirect,'manual');
  return Response.json({data:[{id:12345,name:'legacyqa',displayName:'Fixture'}]});
 };
 assert.deepEqual(await checkVerificationProfile(db,founder,now,env,payload,fetcher),{consistency:'match'});
 assert.equal(await checkVerificationProfile(db,member,now,env,payload,fetcher),null);
 assert.equal((await verificationQueue(db,founder,now,env,{})).requests[0].legacyParticipant,1);
 const state=await ownVerification(db,member,now);
 assert.equal(state.verified,false);
 assert.equal(state.requests[0].legacySource,undefined);
});

test('protected Worker binds ArcID from the web session and requires Turnstile for new submissions',async t=>{
 const {db,makeAccount}=fixture(t);
 const member=makeAccount(crypto.randomUUID(),'web',await sha(token));
 let action='other', at=now, checks=0, consumed=false;
 const fetcher=async (url,options)=>{
  checks++;
  const value=JSON.parse(options.body);
  assert.equal(url,'https://challenges.cloudflare.com/turnstile/v0/siteverify');
  const success=value.response==='synthetic'&&!consumed;
  if(success&&action==='asc_verified_account')consumed=true;
  return Response.json({success,action,hostname:new URL(origin).hostname});
 };
 const worker=createAccountWorker({origin,clock:()=>at,fetcher});
 const request=(op,body={},sendOrigin=origin,cookie=true,bindings=env)=>worker.fetch(new Request(origin+'/api/v1/accounts/'+op,{
  method:'POST',headers:{'Content-Type':'application/json',...(sendOrigin?{Origin:sendOrigin}:{}),
   ...(cookie?{Cookie:'__Host-ascqa='+token}:{})},body:JSON.stringify(body),
 }),{...bindings,ACCOUNT_DB:db});
 const input={id:crypto.randomUUID(),robloxUserId:'12345',robloxUsername:'LegacyQA',support:'',turnstile:'synthetic'};
 assert.equal((await request('verification/submit',input,origin,true,{...env,ASC_VERIFIED_ACCOUNT:''})).status,404);
 assert.equal((await request('verification/submit',input,null,false)).status,404);
 assert.equal((await request('verification/submit',input,origin,false)).status,401);
 assert.equal((await request('verification/submit',{...input,arcId:founderId})).status,400);
 assert.equal((await request('verification/submit',input)).status,400);
 action='asc_verified_account';
 assert.equal((await request('verification/submit',input)).status,200);
 assert.equal((await request('verification/submit',{...input,turnstile:''})).status,200);
 assert.equal(checks,2);
 assert.equal((await request('verification/queue')).status,403);
 const status=await (await request('verification/status')).json();
 assert.equal(status.requests[0].id,input.id);
 assert.equal(status.canReview,false);
 const elevated={action:'verification_review',id:input.id,arcId:member.id,revision:1,decision:'approve',message:'Fixture evidence',evidenceReviewed:true};
 assert.equal((await request('passkey/security/options',elevated)).status,403);
 assert.equal((await request('passkey/security/verify',{response:{id:'fakecredential',type:'public-key',response:{}}})).status,410);
});

test('the default global quota atomically accepts the 150th request and reopens after 24 hours',async t=>{
 const {db,makeAccount,count}=fixture(t);
 for(let i=0;i<149;i++){
  const result=await submitVerification(db,makeAccount(),submission(),now,env);
  assert.equal(result.state,'pending');
 }
 const edge=[makeAccount(),makeAccount()].map(account=>({account,input:submission()}));
 const outcomes=await Promise.all(edge.map(({account,input})=>submitVerification(db,account,input,now,env)));
 assert.equal(outcomes.filter(r=>r.state==='pending').length,1);
 const blocked=outcomes.findIndex(r=>r.status===429);
 assert.ok(blocked>=0);
 assert.equal(outcomes[blocked].retryAfter,day);
 assert.equal(count('asc_verification_requests'),150);
 assert.equal(count('asc_verification_history'),150);
 const {account,input}=edge[blocked];
 assert.equal((await submitVerification(db,account,input,now+day-1,env)).retryAfter,1);
 assert.equal((await submitVerification(db,account,input,now+day,env)).state,'pending');
});

test('retention removes denied and revoked requests and their audits only after 180 days',async t=>{
 const {db,sql,makeAccount,review}=fixture(t);
 const subjects=[];
 for(const [index,state] of ['denied','revoked','approved','pending'].entries()){
  const account=makeAccount(),input=submission({robloxUserId:String(200+index)});
  await submitVerification(db,account,input,now,env);
  if(state==='denied')assert.equal(await review(account,input,'deny'),true);
  if(['revoked','approved'].includes(state))assert.equal(await review(account,input,'approve'),true);
  if(state==='revoked')assert.equal(await review(account,input,'revoke',2),true);
  subjects.push({id:input.id,state});
 }
 await purgeVerification(db,now+180*day);
 assert.equal(sql.prepare('SELECT count(*) AS n FROM asc_verification_requests').get().n,4);
 await purgeVerification(db,now+180*day+1);
 for(const {id,state} of subjects){
  const row=sql.prepare('SELECT status FROM asc_verification_requests WHERE id=?').get(id);
  const audit=sql.prepare('SELECT count(*) AS n FROM asc_verification_history WHERE request_id=?').get(id).n;
  if(['denied','revoked'].includes(state)){
   assert.equal(row,undefined);
   assert.equal(audit,0);
  }else{
   assert.equal(row.status,state);
   assert.ok(audit>0);
  }
 }
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
});

test('Founder approval requires an explicit evidence attestation bound to the WebAuthn action',async t=>{
 const {db,makeAccount,founder,count}=fixture(t);
 const member=makeAccount(),input=submission();
 await submitVerification(db,member,input,now,env);
 const approval={action:'verification_review',id:input.id,arcId:member.id,revision:1,decision:'approve',message:'Reviewed synthetic evidence'};
 assert.equal(parseVerificationReview(approval),null);
 assert.equal(parseVerificationReview({...approval,evidenceReviewed:false}),null);
 assert.equal(parseVerificationReview({...approval,decision:'deny',evidenceReviewed:true}),null);
 assert.equal(await reviewVerification(db,founder,{epoch:0},founder.id+'-key',now,env,approval),false);
 const attested=parseVerificationReview({...approval,evidenceReviewed:true});
 assert.deepEqual(parseVerificationReview(JSON.parse(JSON.stringify(attested))),attested);
 assert.equal(await reviewVerification(db,founder,{epoch:0},founder.id+'-key',now,env,attested),true);
 assert.equal(count('asc_verification_history'),2);
});
