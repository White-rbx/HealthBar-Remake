import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {Buffer} from 'node:buffer';
import {createPasskeyCeremonies} from './passkey.mjs';

const origin='https://arcscriptcenter-account-qa.kogpasan14.workers.dev';
const rpID=new URL(origin).hostname;
const encoder=new TextEncoder();
const b64=x=>Buffer.from(x).toString('base64url');
const concat=(...parts)=>Buffer.concat(parts.map(x=>Buffer.from(x)));
const h=(major,n)=>n<24?Buffer.from([(major<<5)|n]):
 n<256?Buffer.from([(major<<5)|24,n]):
 n<65536?Buffer.from([(major<<5)|25,n>>8,n&255]):null;
const cbor=v=>{
 if(Number.isInteger(v))return v>=0?h(0,v):h(1,-v-1);
 if(typeof v==='string'){const x=encoder.encode(v);return concat(h(3,x.length),x)}
 if(v instanceof Uint8Array||Buffer.isBuffer(v))return concat(h(2,v.length),v);
 if(v instanceof Map){const arr=[h(5,v.size)];for(const [k,val] of v){arr.push(cbor(k),cbor(val))}return concat(...arr)}
 throw Error('Unsupported synthetic test CBOR item');
};
function authData(rpHash,flags,signCount,tail=Buffer.alloc(0)){
 const counter=Buffer.alloc(4);counter.writeUInt32BE(signCount);
 return concat(rpHash,Buffer.from([flags]),counter,tail);
}
function fixture(){
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec(readFileSync(new URL('../../migrations/asc_unified_account_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 sqlite.exec(readFileSync(new URL('../../migrations/asc_passkey_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 sqlite.exec(readFileSync(new URL('../../migrations/asc_passkey_recovery_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 sqlite.exec(readFileSync(new URL('../../migrations/asc_passkey_backup_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 sqlite.exec(readFileSync(new URL('../../migrations/asc_passkey_account_actions_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 for(const name of ['asc_leaderboard_visibility','asc_profile_bio_draft','asc_profile_review','asc_profile_review_actions','asc_shared_profiles'])
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const db={
  prepare(sql){return {bind(...args){return{
   first:async()=>sqlite.prepare(sql).get(...args)||null,
   run:async()=>sqlite.prepare(sql).run(...args),
   all:async()=>({results:sqlite.prepare(sql).all(...args)}),
   execute(){const stmt=sqlite.prepare(sql);return stmt.columns().length?{results:stmt.all(...args)}:{meta:stmt.run(...args)}},
  }}}},
  async batch(operations){sqlite.exec('BEGIN IMMEDIATE');
   try{const data=operations.map(x=>x.execute());sqlite.exec('COMMIT');return data}
   catch(error){sqlite.exec('ROLLBACK');throw error}
  },
 };
 const env={ACCOUNT_DB:db};
 let now=1795440001;
 const service=createPasskeyCeremonies({
  origin,clock:()=>now,rate:async()=>true,
  siteverify:async(req,body)=>body.turnstile==='synthetic_qa_token',
  issueSession:async()=> 'a'.repeat(64),
  loadWebSession:async req=>{
   if(!req.headers.get('Cookie')?.includes('__Host-ascqa=synthetic-session'))return null;
   const row=sqlite.prepare("SELECT * FROM asc_accounts LIMIT 1").get();
   return row?{...row,session_id:'qa-web-session'}:null;
  },
 });
 const req=(flow,headers={})=>new Request(origin+'/api/v1/accounts/passkey/register/verify',{
  method:'POST',headers:{Origin:origin,...(flow?{Cookie:'__Host-ascqa-passkey-flow='+flow}:{}),...headers},
  body:'{}',
 });
 return{sqlite,db,env,service,req,advance:n=>{now+=n}};
}
function flowFrom(response){
 const cookie=response.headers.get('set-cookie')||'';
 const result=cookie.match(/__Host-ascqa-passkey-flow=([0-9a-f]{64})/);
 assert.ok(result,'passkey flow cookie missing');
 return result[1];
}

test('Passkey rate limit separates edge client IPs rather than sharing a global bucket',async()=>{
 const keys=[];
 const service=createPasskeyCeremonies({
  origin,
  rate:async(_env,key)=>{keys.push(key);return true},
  siteverify:async()=>false,
  issueSession:async()=>null,
 });
 for(const ip of ['203.0.113.10','198.51.100.20']){
  const req=new Request(origin+'/api/v1/accounts/passkey/recovery/options',{
   method:'POST',headers:{Origin:origin,'CF-Connecting-IP':ip},body:'{}',
  });
  const reply=await service.handle('passkey/recovery/options',{},req,{});
  assert.equal(reply.status,400);
 }
 assert.deepEqual(keys,[
  'passkey:passkey/recovery/options:ip:203.0.113.10',
  'passkey:passkey/recovery/options:ip:198.51.100.20',
 ]);
});

test('passkey QA schema is additive and does not change existing case/pairing tables',()=>{
 const f=fixture();
 const all=f.sqlite.prepare("SELECT name FROM sqlite_master WHERE type='table'").all().map(x=>x.name);
 for(const name of ['asc_accounts','asc_account_sessions','asc_account_cases',
 'asc_account_pairings','asc_account_verified_links','asc_account_passkeys','asc_account_passkey_flows'])
  assert.ok(all.includes(name),name);
 assert.equal(f.sqlite.prepare('PRAGMA integrity_check').get().integrity_check,'ok');
});

test('passkey challenge binds to the browser, uses strict origin and cannot be replayed',async()=>{
 const f=fixture();
 assert.equal((await f.service.handle('passkey/register/options',{
  username:'qatest_account',presence:true,turnstile:'incorrect',
 },f.req(),f.env)).status,400);
 const started=await f.service.handle('passkey/register/options',{
  username:'qatest_account',presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(started.status,200);
 const options=(await started.json()).options;
 assert.equal(options.rp.id,rpID);
 assert.equal(options.authenticatorSelection.userVerification,'required');
 assert.equal(options.authenticatorSelection.residentKey,'required');
 const flow=flowFrom(started);
 const noCookie=await f.service.handle('passkey/register/verify',{response:{}},f.req(),f.env);
 assert.equal(noCookie.status,410);
 const wrongOrigin=await f.service.handle('passkey/register/verify',{response:{}},
  f.req(flow,{Origin:'https://attacker.invalid'}),f.env);
 assert.equal(wrongOrigin.status,403);
 const invalid=await f.service.handle('passkey/register/verify',{response:{}},f.req(flow),f.env);
 assert.equal(invalid.status,400);
 const replay=await f.service.handle('passkey/register/verify',{response:{}},f.req(flow),f.env);
 assert.equal(replay.status,410);
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_accounts').get().n,0);
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_flows').get().n,0);
});

test('synthetic P-256 passkey registers, signs in and rejects replayed assertions',async()=>{
 const f=fixture();
 const reg=await f.service.handle('passkey/register/options',{
  username:'NewPasskeyUser',presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(reg.status,200);
 const {options}=await reg.json();
 const flow=flowFrom(reg);
 const key=await crypto.subtle.generateKey({name:'ECDSA',namedCurve:'P-256'},true,['sign','verify']);
 const jwk=await crypto.subtle.exportKey('jwk',key.publicKey);
 const cose=cbor(new Map([[1,2],[3,-7],[-1,1],[-2,Buffer.from(jwk.x,'base64url')],[-3,Buffer.from(jwk.y,'base64url')]]));
 const credId=Buffer.from(Array.from({length:32},(_,i)=>i+1));
 const len=Buffer.alloc(2);len.writeUInt16BE(credId.length);
 const hash=new Uint8Array(await crypto.subtle.digest('SHA-256',encoder.encode(rpID)));
 const registrationData=authData(hash,0x45,0,concat(Buffer.alloc(16),len,credId,cose));
 const attestation=cbor(new Map([['fmt','none'],['attStmt',new Map()],['authData',registrationData]]));
 const clientData=encoder.encode(JSON.stringify({type:'webauthn.create',challenge:options.challenge,origin,crossOrigin:false}));
 const registration={
  id:b64(credId),rawId:b64(credId),type:'public-key',authenticatorAttachment:'platform',
  response:{clientDataJSON:b64(clientData),attestationObject:b64(attestation),transports:['internal']},
  clientExtensionResults:{},
 };
 const finish=await f.service.handle('passkey/register/verify',{response:registration},f.req(flow),f.env);
 assert.equal(finish.status,200,await finish.clone().text());
 const registrationResult=await finish.json();
 const account=registrationResult.account;
 const initialCodes=registrationResult.recoveryCodes;
 assert.equal(initialCodes.length,8);
 assert.equal(new Set(initialCodes).size,8);
 assert.ok(initialCodes.every(x=>/^[0-9a-f]{32}$/.test(x)));
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes').get().n,8);
 assert.equal(account.username,'newpasskeyuser');
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_accounts').get().n,1);
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkeys').get().n,1);

 const loginStart=await f.service.handle('passkey/login/options',{},f.req(),f.env);
 assert.equal(loginStart.status,200);
 const loginOptions=(await loginStart.json()).options;
 const loginFlow=flowFrom(loginStart);
 const authenticationData=authData(hash,0x05,1);
 const signedClient=encoder.encode(JSON.stringify({
  type:'webauthn.get',challenge:loginOptions.challenge,origin,crossOrigin:false,
 }));
 const clientHash=new Uint8Array(await crypto.subtle.digest('SHA-256',signedClient));
 const rawSig=new Uint8Array(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,
  concat(authenticationData,clientHash)));
 const derInteger=part=>{
  let x=Buffer.from(part);
  while(x.length>1&&x[0]===0)x=x.subarray(1);
  if(x[0]>=0x80)x=concat(Buffer.from([0]),x);
  return concat(Buffer.from([0x02,x.length]),x);
 };
 const r=derInteger(rawSig.slice(0,32)),s=derInteger(rawSig.slice(32));
 const sig=concat(Buffer.from([0x30,r.length+s.length]),r,s);
 const assertion={id:b64(credId),rawId:b64(credId),type:'public-key',
  response:{clientDataJSON:b64(signedClient),authenticatorData:b64(authenticationData),
   signature:b64(sig),userHandle:b64(encoder.encode(account.id))},
  clientExtensionResults:{},
 };
 const authenticated=await f.service.handle('passkey/login/verify',{response:assertion},
  f.req(loginFlow),f.env);
 assert.equal(authenticated.status,200);
 assert.equal((await authenticated.json()).account.id,account.id);
 assert.equal(f.sqlite.prepare('SELECT counter FROM asc_account_passkeys').get().counter,1);
 const replay=await f.service.handle('passkey/login/verify',{response:assertion},f.req(loginFlow),f.env);
 assert.equal(replay.status,410);

 // A stolen browser session alone must not register an extra credential.
 f.sqlite.prepare(`INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at)
  VALUES(?,?,?,?,?,?)`).run('qa-web-session',account.id,'f'.repeat(64),'web',1795440001,1795449000);
 const unauthorized=await f.service.handle('passkey/backup/options',{},f.req(),f.env);
 assert.equal(unauthorized.status,401);
 const webCookie='__Host-ascqa=synthetic-session';
 const requestWithCookies=flow=>f.req(flow,{Cookie:webCookie+
  (flow?'; __Host-ascqa-passkey-flow='+flow:'')});
 const backupStart=await f.service.handle('passkey/backup/options',{},requestWithCookies(),f.env);
 assert.equal(backupStart.status,200,await backupStart.clone().text());
 const backupFlow=flowFrom(backupStart);
 const backupOptions=(await backupStart.json()).options;
 assert.equal(backupOptions.rpId,rpID);
 assert.equal(backupOptions.userVerification,'required');
 const proofAuth=authData(hash,0x05,2);
 const proofClient=encoder.encode(JSON.stringify({
  type:'webauthn.get',challenge:backupOptions.challenge,origin,crossOrigin:false,
 }));
 const proofClientHash=new Uint8Array(await crypto.subtle.digest('SHA-256',proofClient));
 const rawProof=new Uint8Array(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,
  concat(proofAuth,proofClientHash)));
 const proofR=derInteger(rawProof.slice(0,32)),proofS=derInteger(rawProof.slice(32));
 const proofSig=concat(Buffer.from([0x30,proofR.length+proofS.length]),proofR,proofS);
 const proof={id:b64(credId),rawId:b64(credId),type:'public-key',
  response:{clientDataJSON:b64(proofClient),authenticatorData:b64(proofAuth),
   signature:b64(proofSig),userHandle:b64(encoder.encode(account.id))},clientExtensionResults:{}};
 const authorized=await f.service.handle('passkey/backup/verify-current',
  {response:proof},requestWithCookies(backupFlow),f.env);
 assert.equal(authorized.status,200,await authorized.clone().text());
 const addOptions=(await authorized.json()).options;
 assert.equal(addOptions.rp.id,rpID);
 assert.equal(addOptions.excludeCredentials.length,1);
 const backupId=Buffer.from(Array.from({length:32},(_,i)=>i+150));
 const backupLen=Buffer.alloc(2);backupLen.writeUInt16BE(backupId.length);
 const backupAuth=authData(hash,0x45,0,concat(Buffer.alloc(16),backupLen,backupId,cose));
 const backupAtt=cbor(new Map([['fmt','none'],['attStmt',new Map()],['authData',backupAuth]]));
 const backupClient=encoder.encode(JSON.stringify({
  type:'webauthn.create',challenge:addOptions.challenge,origin,crossOrigin:false,
 }));
 const backupCredential={id:b64(backupId),rawId:b64(backupId),type:'public-key',
  response:{clientDataJSON:b64(backupClient),attestationObject:b64(backupAtt),transports:['internal']},
  clientExtensionResults:{}};
 const addedBackup=await f.service.handle('passkey/backup/verify',{response:backupCredential},
  requestWithCookies(backupFlow),f.env);
 assert.equal(addedBackup.status,200,await addedBackup.clone().text());
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkeys').get().n,2);
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkeys WHERE credential_id=?')
  .get(b64(credId)).n,1,'original Passkey is retained');
 const backupReplay=await f.service.handle('passkey/backup/verify',{response:backupCredential},
  requestWithCookies(backupFlow),f.env);
 assert.equal(backupReplay.status,410);

 const action=(suffix,body,flow)=>f.service.handle('passkey/action/'+suffix,body,requestWithCookies(flow),f.env);
 const target=crypto.randomUUID(),caseId=crypto.randomUUID(),ownCase=crypto.randomUUID(),appealCase=crypto.randomUUID();
 const review={action:'review_case',caseId,decision:'approved',message:'Synthetic review'};
 assert.equal((await action('options',review)).status,403);
 f.sqlite.prepare(`INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at)
 VALUES(?,?,'passkey-only','Other separate QA account',?)`).run(target,'other_qa',1795440001);
 for(const [id,owner] of [[caseId,target],[ownCase,account.id]]){
  f.sqlite.prepare(`INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at)
  VALUES(?,?,'feedback','reviewing','Synthetic feedback',1795440001)`).run(id,owner);
  f.sqlite.prepare("INSERT INTO asc_account_feedback_details(case_id,topic) VALUES(?,'QA topic')").run(id);
 }
 f.sqlite.prepare(`INSERT INTO asc_account_cases(id,account_id,kind,status,reason,appeal,created_at)
 VALUES(?,?,'violation','reviewing','Reviewed case','Synthetic appeal',1795440001)`).run(appealCase,target);
 f.env.ACCOUNT_MODERATOR_IDS=account.id;
 assert.equal((await action('options',{...review,caseId:ownCase})).status,409);
 assert.equal((await action('options',{...review,caseId:appealCase})).status,200);
 delete f.env.ACCOUNT_MODERATOR_IDS;
 Object.assign(f.env,{ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ACCOUNT_FEEDBACK_MODERATOR_IDS:account.id});
 assert.equal((await action('options',{action:'set_status',target,status:'banned',reason:'Synthetic',message:''})).status,403);
 assert.equal((await action('options',{...review,caseId:ownCase})).status,409);
 assert.equal((await action('options',{...review,caseId:appealCase})).status,409);
 const startedReview=await action('options',review);
 assert.equal(startedReview.status,200);
 const reviewFlow=flowFrom(startedReview);
 const reviewOptions=(await startedReview.json()).options;
 assert.equal(reviewOptions.userVerification,'required');
 const reviewAuth=authData(hash,0x05,3);
 const reviewClient=encoder.encode(JSON.stringify({
  type:'webauthn.get',challenge:reviewOptions.challenge,origin,crossOrigin:false,
 }));
 const reviewHash=await crypto.subtle.digest('SHA-256',reviewClient);
 const rawReview=new Uint8Array(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,concat(reviewAuth,reviewHash)));
 const reviewR=derInteger(rawReview.slice(0,32)),reviewS=derInteger(rawReview.slice(32));
 const response={...proof,response:{...proof.response,clientDataJSON:b64(reviewClient),authenticatorData:b64(reviewAuth),
  signature:b64(concat(Buffer.from([0x30,reviewR.length+reviewS.length]),reviewR,reviewS))}};
 // Verify consumes the stored, allowlisted action instead of any replacement form data.
 assert.equal((await action('verify',{response,decision:'denied'},reviewFlow)).status,200);
 assert.equal((await action('verify',{response},reviewFlow)).status,410);
 assert.equal(f.sqlite.prepare('SELECT status FROM asc_account_cases WHERE id=?').get(caseId).status,'approved');
 
 // Dedicated signed profile decision cannot use the ordinary action flow.
 const profileAction=(suffix,body,flow)=>f.service.handle('passkey/profile-review/'+suffix,body,requestWithCookies(flow),f.env);
 const requestId=crypto.randomUUID();
 f.sqlite.prepare("INSERT INTO asc_account_leaderboard_visibility VALUES(?,1,1,0,1795440001)").run(target);
 f.sqlite.prepare("INSERT INTO asc_account_profile_review(account_id,request_id,nickname,banner_color,bio,submitted_at) SELECT id,?,nickname,banner_color,'',1795440001 FROM asc_accounts WHERE id=?").run(requestId,target);
 const profileDecision={action:'review_profile',requestId,decision:'approved'};
 assert.equal((await profileAction('options',profileDecision)).status,404);
 Object.assign(f.env,{ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ASC_ACCOUNT_LEADERBOARD_PREVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_BIO:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_REVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_MODERATION:'isolated-qa-enabled'});
 assert.equal((await profileAction('options',profileDecision)).status,403,'account moderation does not grant profile review');
 delete f.env.ACCOUNT_MODERATOR_IDS;
 delete f.env.ACCOUNT_FEEDBACK_MODERATOR_IDS;
 f.env.ACCOUNT_PROFILE_MODERATOR_IDS=account.id;
 assert.equal((await action('options',review)).status,403,'profile moderation does not grant account review');
 assert.equal((await action('options',profileDecision)).status,400);
 const profileStart=await profileAction('options',profileDecision);
 assert.equal(profileStart.status,200,await profileStart.clone().text());
 const profileFlow=flowFrom(profileStart);
 const profileOptions=(await profileStart.json()).options;
 const pa=authData(hash,0x05,4);
 const pc=encoder.encode(JSON.stringify({type:'webauthn.get',challenge:profileOptions.challenge,origin,crossOrigin:false}));
 const ph=await crypto.subtle.digest('SHA-256',pc);
 const ps=new Uint8Array(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,concat(pa,ph)));
 const pr=derInteger(ps.slice(0,32)),pS=derInteger(ps.slice(32));
 const profileResponse={...proof,response:{...proof.response,clientDataJSON:b64(pc),authenticatorData:b64(pa),signature:b64(concat(Buffer.from([0x30,pr.length+pS.length]),pr,pS))}};
 assert.equal((await action('verify',{response:profileResponse},profileFlow)).status,410);
 assert.equal((await profileAction('verify',{response:profileResponse,decision:'denied'},profileFlow)).status,200);
 assert.equal((await profileAction('verify',{response:profileResponse},profileFlow)).status,410);
 assert.equal(f.sqlite.prepare('SELECT decision FROM asc_account_profile_review WHERE request_id=?').get(requestId).decision,'approved');
 f.env.ASC_ACCOUNT_SHARED_PROFILES='isolated-qa-enabled';
 const reporter=crypto.randomUUID();
 f.sqlite.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,'reporter_fixture','unused','QA reporter',1795440001)").run(reporter);
 const report=f.sqlite.prepare("INSERT INTO asc_account_profile_reports(request_id,reporter_id,reason,created_at) VALUES(?,?,'other',1795440001) RETURNING id").get(requestId,reporter);
 const reportDecision={...profileDecision,decision:'denied',reportFence:report.id};
 const reportStart=await profileAction('options',reportDecision);
 assert.equal(reportStart.status,200);
 const reportFlow=flowFrom(reportStart);
 const reportOptions=(await reportStart.json()).options;
 assert.equal(reportOptions.userVerification,'required');
 const ra=authData(hash,0x05,5);
 const rc=encoder.encode(JSON.stringify({type:'webauthn.get',challenge:reportOptions.challenge,origin,crossOrigin:false}));
 const rh=await crypto.subtle.digest('SHA-256',rc);
 const rs=new Uint8Array(await crypto.subtle.sign({name:'ECDSA',hash:'SHA-256'},key.privateKey,concat(ra,rh)));
 const rr=derInteger(rs.slice(0,32)),rS=derInteger(rs.slice(32));
 const reportResponse={...proof,response:{...proof.response,clientDataJSON:b64(rc),authenticatorData:b64(ra),signature:b64(concat(Buffer.from([0x30,rr.length+rS.length]),rr,rS))}};
 assert.equal((await profileAction('verify',{response:reportResponse},reportFlow)).status,200);
 assert.equal((await profileAction('verify',{response:reportResponse},reportFlow)).status,410);
 assert.equal(f.sqlite.prepare('SELECT decision FROM asc_account_profile_review WHERE request_id=?').get(requestId).decision,'denied');
 assert.ok(f.sqlite.prepare('SELECT reviewed_at FROM asc_account_profile_reports WHERE id=?').get(report.id).reviewed_at);
 // Recovery requires the *actual* stored offline code, plus Turnstile and a
 // newly user-verified WebAuthn credential. This synthetic flow uses no users.
 f.sqlite.prepare(`INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at)
 VALUES(?,?,?,?,?,?)`).run('old-loader',account.id,'e'.repeat(64),'loader',1795440001,1795449000);
 f.sqlite.prepare(`INSERT INTO asc_account_cases(id,account_id,kind,reason,created_at)
 VALUES(?,?,?,?,?)`).run('qa-case-preserve',account.id,'feedback','Preserved case',1795440001);
 const wrong=await f.service.handle('passkey/recovery/options',{
  username:'NewPasskeyUser',code:'0'.repeat(32),presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(wrong.status,401);
 const recoveryStart=await f.service.handle('passkey/recovery/options',{
  username:'NewPasskeyUser',code:initialCodes[0],presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(recoveryStart.status,200,await recoveryStart.clone().text());
 const recoveryFlow=flowFrom(recoveryStart);
 const recoveryOptions=(await recoveryStart.json()).options;
 assert.equal(recoveryOptions.rp.id,rpID);
 // Model two still-pending recovery challenges, one using the same offline
 // code and one using a different code, BEFORE the first recovery succeeds.
 const duplicateStart=await f.service.handle('passkey/recovery/options',{
  username:'NewPasskeyUser',code:initialCodes[0],presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 const alternateStart=await f.service.handle('passkey/recovery/options',{
  username:'NewPasskeyUser',code:initialCodes[1],presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(duplicateStart.status,200);
 assert.equal(alternateStart.status,200);
 const duplicateFlow=flowFrom(duplicateStart),alternateFlow=flowFrom(alternateStart);
 const duplicateOptions=(await duplicateStart.json()).options;
 const alternateOptions=(await alternateStart.json()).options;
 const nextCredId=Buffer.from(Array.from({length:32},(_,i)=>i+70));
 const nextLength=Buffer.alloc(2);nextLength.writeUInt16BE(nextCredId.length);
 const nextAuth=authData(hash,0x45,0,concat(Buffer.alloc(16),nextLength,nextCredId,cose));
 const nextAttestation=cbor(new Map([['fmt','none'],['attStmt',new Map()],['authData',nextAuth]]));
 const nextClient=encoder.encode(JSON.stringify({
  type:'webauthn.create',challenge:recoveryOptions.challenge,origin,crossOrigin:false,
 }));
 const recoveryCredential={
  id:b64(nextCredId),rawId:b64(nextCredId),type:'public-key',authenticatorAttachment:'platform',
  response:{clientDataJSON:b64(nextClient),attestationObject:b64(nextAttestation),transports:['internal']},
  clientExtensionResults:{},
 };
 const restored=await f.service.handle('passkey/recovery/verify',{
  response:recoveryCredential,
 },f.req(recoveryFlow),f.env);
 assert.equal(restored.status,200,await restored.clone().text());
 const restoredData=await restored.json();
 assert.equal(restoredData.account.id,account.id);
 assert.equal(restoredData.recoveryCodes.length,8);
 assert.ok(restoredData.recoveryCodes.every(x=>!initialCodes.includes(x)));
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkeys').get().n,1);
 assert.equal(f.sqlite.prepare('SELECT credential_id FROM asc_account_passkeys').get().credential_id,b64(nextCredId));
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes').get().n,8);
 assert.equal(f.sqlite.prepare('SELECT revoked_at FROM asc_account_sessions WHERE id=?')
  .get('old-loader').revoked_at,1795440001);
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_cases WHERE id=?')
  .get('qa-case-preserve').n,1);
 assert.equal(f.sqlite.prepare('SELECT epoch FROM asc_accounts WHERE id=?').get(account.id).epoch,1);
 // Each competing browser supplies a valid synthetic signed WebAuthn
 // registration for ITS challenge. Neither may restore using an old code.
 function competingCredential(opts,idOffset){
  const id=Buffer.from(Array.from({length:32},(_,i)=>i+idOffset));
  const size=Buffer.alloc(2);size.writeUInt16BE(id.length);
  const data=authData(hash,0x45,0,concat(Buffer.alloc(16),size,id,cose));
  const att=cbor(new Map([['fmt','none'],['attStmt',new Map()],['authData',data]]));
  const client=encoder.encode(JSON.stringify({
   type:'webauthn.create',challenge:opts.challenge,origin,crossOrigin:false,
  }));
  return {id:b64(id),rawId:b64(id),type:'public-key',authenticatorAttachment:'platform',
   response:{clientDataJSON:b64(client),attestationObject:b64(att),transports:['internal']},
   clientExtensionResults:{}};
 }
 for(const [flow,opts,offset] of [
  [duplicateFlow,duplicateOptions,110],
  [alternateFlow,alternateOptions,190],
 ]){
  const refused=await f.service.handle('passkey/recovery/verify',{
   response:competingCredential(opts,offset),
  },f.req(flow),f.env);
  assert.equal(refused.status,409,'stale competing recovery must fail after code rotation');
  const repeat=await f.service.handle('passkey/recovery/verify',{
   response:competingCredential(opts,offset),
  },f.req(flow),f.env);
  assert.equal(repeat.status,410,'rejected recovery challenge remains one-use');
 }
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkeys').get().n,1,
  'competing recovery must not replace newly restored Passkey');
 assert.equal(f.sqlite.prepare('SELECT credential_id FROM asc_account_passkeys').get().credential_id,
  b64(nextCredId),'competing recovery must preserve new credential');
 assert.equal(f.sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes').get().n,8,
  'competing recovery cannot destroy freshly rotated recovery codes');
 assert.equal(f.sqlite.prepare('SELECT epoch FROM asc_accounts WHERE id=?').get(account.id).epoch,1,
  'failed recovery must not advance account epoch');
 const oldCode=await f.service.handle('passkey/recovery/options',{
  username:'NewPasskeyUser',code:initialCodes[1],presence:true,turnstile:'synthetic_qa_token',
 },f.req(),f.env);
 assert.equal(oldCode.status,401,'all previous recovery codes are invalidated');
 const recoveryReplay=await f.service.handle('passkey/recovery/verify',{
  response:recoveryCredential,
 },f.req(recoveryFlow),f.env);
 assert.equal(recoveryReplay.status,410,'recovered challenge cannot be replayed');
});
