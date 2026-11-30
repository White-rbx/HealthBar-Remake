// Isolated QA passkey ceremonies. NEVER activate without staged schema and runtime QA.
// No password hashing on Workers Free; only authenticated, user-verified WebAuthn.
// The verifier is the maintained @simplewebauthn/server library, not custom CBOR/COSE.
import {
 generateRegistrationOptions, verifyRegistrationResponse,
 generateAuthenticationOptions, verifyAuthenticationResponse,
} from '@simplewebauthn/server';
import {Buffer} from 'node:buffer';
import {randomHex,sha} from './security.mjs';
import {executeAction,mayModerate,mayReviewFeedback,mayExecuteAction,reviewCaseSnapshot,readAction} from './account-actions.mjs';
import {applyProfileReviewDecision,parseReviewDecision,profileModerationEnabled,mayReviewProfiles} from './profile-review-candidate.mjs';
import {accountProfile} from './moderation.mjs';
import {accountSecurityEnabled,cancelDeletion,deletionStatus,executeSecurityAction,moderationDigest,newRecoveryCodes,parseSecurityAction} from './account-security.mjs';
import {changeTrustedDevices,deviceCookie,readDeviceAction,rememberBrowser,trustedDevicesEnabled} from './trusted-devices.mjs';
import {migrateLegacy,readLegacyAction} from './legacy-account.mjs';
import {legacyRobloxLink,robloxLinkAvailable} from './legacy-roblox-link.mjs';

import {isVerificationFounder,parseVerificationReview,reviewVerification,verifiedAccountEnabled} from './verified-account.mjs';

const usernameRE=/^[A-Za-z0-9_]{3,24}$/;
const credentialRE=/^[A-Za-z0-9_-]{8,2048}$/;
const recoveryCodeRE=/^[0-9a-f]{32}$/;
const recoveryCodes=newRecoveryCodes;
const FLOW_COOKIE='__Host-ascqa-passkey-flow';
const ttl=300;
const textEncoder=new TextEncoder();
const headers={
 'Cache-Control':'private, no-store','X-Content-Type-Options':'nosniff',
 'X-Frame-Options':'DENY','Referrer-Policy':'no-referrer','X-Robots-Tag':'noindex, nofollow',
};
const flowCookie=(value,age)=>FLOW_COOKIE+'='+value+'; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age='+age;
function readFlowCookie(request){
 const tokens=(request.headers.get('Cookie')||'').split(';').map(x=>x.trim()).filter(x=>x.startsWith(FLOW_COOKIE+'='));
 return tokens.length===1?tokens[0].slice(FLOW_COOKIE.length+1):null;
}
function send(status,body,{issuedSession,clearSession=false,clearFlow=false,setFlow,trustCookie,legacyFlowCookie}={}){
 const h=new Headers({...headers,'Content-Type':'application/json; charset=utf-8'});
 if(issuedSession)h.append('Set-Cookie','__Host-ascqa='+issuedSession+'; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age=28800');
 if(clearSession)h.append('Set-Cookie','__Host-ascqa=; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age=0');
 if(clearFlow)h.append('Set-Cookie',flowCookie('',0));
 if(setFlow)h.append('Set-Cookie',flowCookie(setFlow,ttl));
 if(trustCookie)h.append('Set-Cookie',trustCookie);
 if(legacyFlowCookie)h.append('Set-Cookie',legacyFlowCookie);
 return new Response(JSON.stringify(body),{status,headers:h});
}
const reject=(status,code,options={})=>send(status,{ok:false,code},options);
const approve=(body,options={})=>send(200,{ok:true,...body},options);

function validResponse(x){
 return x&&typeof x==='object'&&!Array.isArray(x)
  && typeof x.id==='string'&&credentialRE.test(x.id)
  && typeof x.type==='string'&&x.type==='public-key'
  && x.response&&typeof x.response==='object'&&!Array.isArray(x.response);
}
function limitedTransports(x){
 const arr=Array.isArray(x)?x.filter(v=>typeof v==='string'&&/^[a-z-]{2,30}$/.test(v)).slice(0,8):[];
 return JSON.stringify(arr);
}
function flowRow(db,token,now,purpose){
 return db.prepare('DELETE FROM asc_account_passkey_flows WHERE flow_hash=? AND purpose=? AND expires_at>? RETURNING *')
  .bind(token,purpose,now).first();
}

export function createPasskeyCeremonies({
 origin='https://arcscriptcenter-account-qa.kogpasan14.workers.dev',
 clock=()=>Math.floor(Date.now()/1000),
 siteverify,
 issueSession,
 rate,
 loadWebSession,
 fetcher=fetch,
}={}){
 if(typeof siteverify!=='function'||typeof issueSession!=='function'||typeof rate!=='function')
  throw new Error('Passkey QA requires its trusted account gateway');
 const rpID=new URL(origin).hostname;
 async function startFlow(db,purpose,username,accountId,challenge,now){
  const value=randomHex(32),hash=await sha(value);
  // Opportunistic cleanup. No established Account Case or session is deleted here.
  await db.prepare('DELETE FROM asc_account_passkey_flows WHERE expires_at<=?').bind(now).run();
  await db.prepare('INSERT INTO asc_account_passkey_flows(flow_hash,challenge,purpose,username,proposed_account_id,created_at,expires_at) VALUES(?,?,?,?,?,?,?)')
   .bind(hash,challenge,purpose,username,accountId,now,now+ttl).run();
  return value;
 }
 async function getBackupCookie(request){
  const value=readFlowCookie(request);
  return value&&/^[0-9a-f]{64}$/.test(value)?await sha(value):null;
 }
 async function webAccount(db,request,now){
  return typeof loadWebSession==='function'?loadWebSession(request,db,now):null;
 }
 async function consume(db,request,now,purpose){
  const token=readFlowCookie(request);
  if(!token||!/^[0-9a-f]{64}$/.test(token))return null;
  return flowRow(db,await sha(token),now,purpose);
 }
 async function securityChallenge(db,account,action,now){
  const keys=await db.prepare('SELECT credential_id,transports_json FROM asc_account_passkeys WHERE account_id=?')
   .bind(account.id).all();
  if(!keys.results?.length)return null;
  const options=await generateAuthenticationOptions({rpID,userVerification:'required',timeout:60000,
   allowCredentials:keys.results.map(k=>({id:k.credential_id,transports:JSON.parse(k.transports_json)})),
  });
  const cookie=randomHex(32);
  await db.prepare(`INSERT INTO asc_account_security_flows(flow_hash,account_id,session_id,epoch,challenge,payload,expires_at)
   VALUES(?,?,?,?,?,?,?)`).bind(await sha(cookie),account.id,account.session_id??null,account.epoch,
    options.challenge,JSON.stringify(action),now+ttl).run();
  return {options,cookie};
 }
 return {
  async handle(op,body,request,env){
   const db=env.ACCOUNT_DB,now=clock();
   if(request.headers.get('Origin')!==origin)return reject(403,'forbidden');
   if(request.headers.has('Sec-Fetch-Site')&&request.headers.get('Sec-Fetch-Site')!=='same-origin')
    return reject(403,'forbidden');
   // Use the same trusted edge IP as the outer Worker gateway; a shared
   // per-operation bucket would let one QA client throttle all other testers.
   const edgeIp=request.headers.get('CF-Connecting-IP')||'unknown';
   if(!await rate(env,'passkey:'+op+':ip:'+edgeIp))return reject(429,'rate_limited');
   const securityEnabled=accountSecurityEnabled(env);
   const trustedDevices=trustedDevicesEnabled(env);
   if(op.startsWith('passkey/security/')){
    if(!securityEnabled)return reject(404,'not_found');
    const cancellation=op==='passkey/security/cancel';
    const account=cancellation?null:await webAccount(db,request,now);
    if(!cancellation&&!account)return reject(401,'session_expired');
    if(account&&!await rate(env,'passkey:security:account:'+account.id))return reject(429,'rate_limited');
    if(op==='passkey/security/options'){
     const verification=verifiedAccountEnabled(env,origin)&&parseVerificationReview(body);
     if(verification&&!isVerificationFounder(account,env))return reject(403,'forbidden');
     const action=parseSecurityAction(body)||(trustedDevices?readDeviceAction(body):null)||readLegacyAction(body,env)||verification;
     if(!action)return reject(400,'invalid_input');
     if(action.action==='link_roblox'&&!robloxLinkAvailable(env))return reject(503,'migration_unavailable');
     const next=await securityChallenge(db,account,action,now);
     return next?approve({options:next.options},{setFlow:next.cookie}):reject(409,'passkey_required');
    }
    if(!validResponse(body.response)||Object.keys(body).length!==1)return reject(400,'invalid_input',{clearFlow:true});
    const digest=await getBackupCookie(request);
    if(!digest)return reject(410,'challenge_expired',{clearFlow:true});
    const flow=await db.prepare(`DELETE FROM asc_account_security_flows
     WHERE flow_hash=? AND expires_at>? AND session_id IS ? AND (? IS NULL OR account_id=?) RETURNING *`)
     .bind(digest,now,account?.session_id??null,account?.id??null,account?.id??null).first();
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    const key=await db.prepare('SELECT * FROM asc_account_passkeys WHERE credential_id=? AND account_id=?')
     .bind(body.response.id,flow.account_id).first();
    const handle=body.response.response.userHandle;
    if(!key||(handle!=null&&(typeof handle!=='string'||Buffer.from(handle,'base64url').toString('utf8')!==flow.account_id)))
     return reject(401,'passkey_verification_failed',{clearFlow:true});
    let proof;
    try{
     proof=await verifyAuthenticationResponse({response:body.response,expectedChallenge:flow.challenge,expectedOrigin:origin,
      expectedRPID:rpID,requireUserVerification:true,credential:{id:key.credential_id,
       publicKey:new Uint8Array(Buffer.from(key.public_key_b64url,'base64url')),
       counter:key.counter,transports:JSON.parse(key.transports_json)}});
    }catch{return reject(401,'passkey_verification_failed',{clearFlow:true});}
    const checkedAt=clock();
    if(!proof.verified||checkedAt>=flow.expires_at)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const updated=await db.prepare('UPDATE asc_account_passkeys SET counter=?,last_used_at=? WHERE credential_id=? AND counter=? RETURNING credential_id')
     .bind(proof.authenticationInfo.newCounter,checkedAt,key.credential_id,key.counter).first();
    if(!updated)return reject(409,'retry',{clearFlow:true});
    if(cancellation){
     const cancelled=await cancelDeletion(db,flow,key.credential_id,checkedAt);
     return cancelled?approve({cancelled:true},{clearSession:true,clearFlow:true}):reject(409,'no_status_change',{clearFlow:true});
    }
    const payload=JSON.parse(flow.payload);
    if(payload.action==='verification_review'){
     const review=verifiedAccountEnabled(env,origin)&&parseVerificationReview(payload);
     if(!review||!isVerificationFounder(account,env))return reject(403,'forbidden',{clearFlow:true});
     const changed=await reviewVerification(db,account,flow,key.credential_id,checkedAt,env,review);
     return changed?approve({reviewed:true},{clearFlow:true}):reject(409,'no_status_change',{clearFlow:true});
    }
    const legacy=readLegacyAction(payload,env);
    if(legacy?.action==='link_roblox'){
     if(!robloxLinkAvailable(env))return reject(503,'migration_unavailable',{clearFlow:true});
     try{
      const start=await legacyRobloxLink({env,origin,clock,fetcher}).start(account,flow.epoch,key.credential_id);
      return approve({authorizationUrl:start.authorizationUrl},{clearFlow:true,legacyFlowCookie:start.flowCookie});
     }catch{return reject(409,'migration_unavailable',{clearFlow:true});}
    }
    const devices=trustedDevices&&readDeviceAction(payload);
    const result=legacy?.action==='migrate_legacy'?await migrateLegacy(db,account,flow,key.credential_id,checkedAt,env,legacy.revision)
     :devices?await changeTrustedDevices(db,account,flow,key.credential_id,checkedAt,request)
     :await executeSecurityAction(db,account,flow,key.credential_id,checkedAt);
    if(!result)return reject(409,'no_status_change',{clearFlow:true});
    const {clearDevice,...safe}=result;
    return approve(safe,{clearFlow:true,clearSession:result.signedOut,
     trustCookie:trustedDevices&&(clearDevice||result.signedOut||payload.action==='rotate_recovery'||payload.action==='remove_passkey')?deviceCookie():undefined});
   }
   if(['passkey/action/options','passkey/action/verify','passkey/profile-review/options','passkey/profile-review/verify'].includes(op)){
    const profileAction=op.startsWith('passkey/profile-review/');
    if(profileAction&&!profileModerationEnabled(env))return reject(404,'not_found');
    const flowTable=profileAction?'asc_account_profile_review_actions':'asc_account_passkey_actions';
    const account=await webAccount(db,request,now);
    if(!account)return reject(401,'session_expired');
    if(!await rate(env,'passkey:action:account:'+account.id))return reject(429,'rate_limited');
    if(op.endsWith('/options')){
     const action=profileAction?parseReviewDecision(body):readAction(body);
     if(!action)return reject(400,'invalid_input');
     if(profileAction?!mayReviewProfiles(account,env):!mayExecuteAction(account,action.action,env))return reject(403,'forbidden');
     if(!profileAction&&action.action==='review_case'){
      action.snapshot=await reviewCaseSnapshot(db,account,action.caseId,now,env);
      if(!action.snapshot)return reject(409,'no_status_change');
     }
     const keys=await db.prepare('SELECT credential_id,transports_json FROM asc_account_passkeys WHERE account_id=?')
      .bind(account.id).all();
     if(!keys.results?.length)return reject(403,'reauth_required');
     const options=await generateAuthenticationOptions({
      rpID,timeout:60000,userVerification:'required',
      allowCredentials:keys.results.map(key=>({id:key.credential_id,transports:JSON.parse(key.transports_json)})),
     });
     const cookieValue=randomHex(32);
     await db.batch([
      db.prepare('DELETE FROM '+flowTable+' WHERE expires_at<=?').bind(now),
      db.prepare(`
       INSERT INTO ${flowTable}(flow_hash,account_id,session_id,challenge,action,payload,expires_at)
       VALUES(?,?,?,?,?,?,?)
      `).bind(await sha(cookieValue),account.id,account.session_id,options.challenge,action.action,JSON.stringify(action),now+ttl),
     ]);
     return approve({options},{setFlow:cookieValue});
    }
    const digest=await getBackupCookie(request);
    if(!digest||!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    const flow=await db.prepare(`
     DELETE FROM ${flowTable}
     WHERE flow_hash=? AND account_id=? AND session_id=? AND expires_at>? RETURNING *
    `).bind(digest,account.id,account.session_id,now).first();
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(profileAction?!mayReviewProfiles(account,env):!mayExecuteAction(account,flow.action,env))return reject(403,'forbidden',{clearFlow:true});
    const key=await db.prepare('SELECT * FROM asc_account_passkeys WHERE credential_id=? AND account_id=?')
     .bind(body.response.id,account.id).first();
    const handle=body.response.response.userHandle;
    if(!key||(handle!=null&&(typeof handle!=='string'||Buffer.from(handle,'base64url').toString('utf8')!==account.id)))
     return reject(401,'passkey_verification_failed',{clearFlow:true});
    let verified;
    try{
     verified=await verifyAuthenticationResponse({
      response:body.response,expectedChallenge:flow.challenge,expectedOrigin:origin,
      expectedRPID:rpID,requireUserVerification:true,
      credential:{id:key.credential_id,counter:key.counter,transports:JSON.parse(key.transports_json),
       publicKey:new Uint8Array(Buffer.from(key.public_key_b64url,'base64url'))},
     });
    }catch{return reject(401,'passkey_verification_failed',{clearFlow:true})}
    if(!verified.verified)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const checkedAt=clock();
    if(flow.expires_at<=checkedAt)return reject(410,'challenge_expired',{clearFlow:true});
    const current=await db.prepare(`
     UPDATE asc_account_passkeys SET counter=?,last_used_at=?
     WHERE credential_id=? AND account_id=? AND counter=? RETURNING credential_id
    `).bind(verified.authenticationInfo.newCounter,checkedAt,key.credential_id,account.id,key.counter).first();
    if(!current)return reject(409,'retry',{clearFlow:true});
    const changed=profileAction?await applyProfileReviewDecision(db,account,JSON.parse(flow.payload),checkedAt,env):
     await executeAction(db,account,JSON.parse(flow.payload),checkedAt,env);
    return changed?approve({},{clearFlow:true}):reject(409,'no_status_change',{clearFlow:true});
   }
   if(op==='passkey/register/options'){
    if(!usernameRE.test(body.username||'')||body.presence!==true)return reject(400,'invalid_input');
    if(!await rate(env,'passkey:register:name:'+await sha(body.username.toLowerCase())))
     return reject(429,'rate_limited');
    const verified=await siteverify(request,body,env,origin,fetch);
    if(verified===null)return reject(503,'verification_unavailable');
    if(!verified)return reject(400,'verification_required');
    const username=body.username.toLowerCase();
    if(await db.prepare('SELECT id FROM asc_accounts WHERE username=?').bind(username).first())
     return reject(409,'username_unavailable');
    if(securityEnabled&&await db.prepare('SELECT 1 FROM asc_account_moderation_retention WHERE subject_digest=? AND expires_at>?')
     .bind(await moderationDigest(env.ACCOUNT_TOTP_KEY,username),now).first())return reject(409,'username_unavailable');
    const proposed=crypto.randomUUID();
    const options=await generateRegistrationOptions({
     rpName:'ArcScriptCenter Account QA',rpID,
     userID:textEncoder.encode(proposed),userName:username,userDisplayName:body.username,
     attestationType:'none',timeout:60000,
     supportedAlgorithmIDs:[-7],
     authenticatorSelection:{residentKey:'required',requireResidentKey:true,userVerification:'required'},
    });
    const flow=await startFlow(db,'register',username,proposed,options.challenge,now);
    return approve({options},{setFlow:flow});
   }
   if(op==='passkey/backup/options'){
    const account=await webAccount(db,request,now);
    if(!account)return reject(401,'session_expired');
    if(account.status==='banned')return reject(403,'account_banned');
    if(!await rate(env,'passkey:backup:account:'+account.id))return reject(429,'rate_limited');
    const rows=await db.prepare('SELECT credential_id,transports_json FROM asc_account_passkeys WHERE account_id=? ORDER BY created_at').bind(account.id).all();
    const keys=rows.results||[];
    if(!keys.length)return reject(409,'passkey_required');
    if(keys.length>=5)return reject(409,'passkey_limit');
    const options=await generateAuthenticationOptions({
     rpID,userVerification:'required',timeout:60000,
     allowCredentials:keys.map(k=>({id:k.credential_id,transports:JSON.parse(k.transports_json)})),
    });
    const flow=randomHex(32),digest=await sha(flow);
    await db.prepare('DELETE FROM asc_account_passkey_backup_flows WHERE expires_at<=?').bind(now).run();
    await db.prepare('INSERT INTO asc_account_passkey_backup_flows (flow_hash,account_id,session_id,challenge,step,created_at,expires_at) VALUES(?,?,?,?,?,?,?)')
     .bind(digest,account.id,account.session_id,options.challenge,'reauth',now,now+ttl).run();
    return approve({options},{setFlow:flow});
   }
   if(op==='passkey/backup/verify-current'){
    const account=await webAccount(db,request,now),digest=await getBackupCookie(request);
    if(!account||!digest)return reject(401,'session_expired');
    const flow=await db.prepare("SELECT * FROM asc_account_passkey_backup_flows WHERE flow_hash=? AND account_id=? AND session_id=? AND step='reauth' AND expires_at>?")
     .bind(digest,account.id,account.session_id,now).first();
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    const key=await db.prepare('SELECT * FROM asc_account_passkeys WHERE credential_id=? AND account_id=?')
     .bind(body.response.id,account.id).first();
    if(!key)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const handle=body.response.response?.userHandle;
    if(handle!=null&&
      (typeof handle!=='string'||Buffer.from(handle,'base64url').toString('utf8')!==account.id))
     return reject(401,'passkey_verification_failed',{clearFlow:true});
    let verified;
    try{
     verified=await verifyAuthenticationResponse({
      response:body.response,expectedChallenge:flow.challenge,
      expectedOrigin:origin,expectedRPID:rpID,requireUserVerification:true,
      credential:{
       id:key.credential_id,publicKey:new Uint8Array(Buffer.from(key.public_key_b64url,'base64url')),
       counter:key.counter,transports:JSON.parse(key.transports_json),
      },
     });
    }catch{return reject(401,'passkey_verification_failed',{clearFlow:true})}
    if(!verified.verified)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const updated=await db.prepare('UPDATE asc_account_passkeys SET counter=?,last_used_at=? WHERE credential_id=? AND account_id=? AND counter=? RETURNING credential_id')
     .bind(verified.authenticationInfo.newCounter,now,key.credential_id,account.id,key.counter).first();
    if(!updated)return reject(409,'retry',{clearFlow:true});
    const keys=await db.prepare('SELECT credential_id,transports_json FROM asc_account_passkeys WHERE account_id=?').bind(account.id).all();
    const options=await generateRegistrationOptions({
     rpName:'ArcScriptCenter Account QA',rpID,userID:textEncoder.encode(account.id),
     userName:account.username,userDisplayName:account.nickname,
     supportedAlgorithmIDs:[-7],attestationType:'none',timeout:60000,
     authenticatorSelection:{residentKey:'required',requireResidentKey:true,userVerification:'required'},
     excludeCredentials:(keys.results||[]).map(k=>({id:k.credential_id,transports:JSON.parse(k.transports_json)})),
    });
    const next=await db.prepare("UPDATE asc_account_passkey_backup_flows SET step='enroll',challenge=?,expires_at=? WHERE flow_hash=? AND account_id=? AND session_id=? AND step='reauth' AND expires_at>? RETURNING flow_hash")
     .bind(options.challenge,now+ttl,digest,account.id,account.session_id,now).first();
    return next?approve({options}):reject(410,'challenge_expired',{clearFlow:true});
   }
   if(op==='passkey/backup/verify'){
    const account=await webAccount(db,request,now),digest=await getBackupCookie(request);
    if(!account||!digest)return reject(401,'session_expired');
    const flow=await db.prepare("DELETE FROM asc_account_passkey_backup_flows WHERE flow_hash=? AND account_id=? AND session_id=? AND step='enroll' AND expires_at>? RETURNING *")
     .bind(digest,account.id,account.session_id,now).first();
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    let result;
    try{
     result=await verifyRegistrationResponse({
      response:body.response,expectedChallenge:flow.challenge,
      expectedOrigin:origin,expectedRPID:rpID,requireUserVerification:true,
     });
    }catch{return reject(400,'passkey_verification_failed',{clearFlow:true})}
    const credential=result.registrationInfo?.credential;
    if(!result.verified||!credential||!credentialRE.test(credential.id))
     return reject(400,'passkey_verification_failed',{clearFlow:true});
    const publicKey=Buffer.from(credential.publicKey).toString('base64url');
    if(!publicKey||publicKey.length>2048)return reject(400,'passkey_verification_failed',{clearFlow:true});
    const row=await db.prepare(`INSERT INTO asc_account_passkeys
     (credential_id,account_id,public_key_b64url,counter,transports_json,created_at)
     SELECT ?,?,?,?,?,? WHERE (SELECT COUNT(*) FROM asc_account_passkeys WHERE account_id=?)<5
     AND EXISTS (SELECT 1 FROM asc_account_sessions WHERE id=? AND account_id=? AND scope='web'
      AND expires_at>? AND revoked_at IS NULL) RETURNING credential_id`)
     .bind(credential.id,account.id,publicKey,credential.counter,
      limitedTransports(body.response.response.transports),now,account.id,account.session_id,account.id,clock()).first();
    return row?approve({added:true},{clearFlow:true}):
     reject(409,'retry',{clearFlow:true});
   }
   if(op==='passkey/recovery/options'){
    if(!usernameRE.test(body.username||'')||typeof body.code!=='string'||
       !recoveryCodeRE.test(body.code.toLowerCase())||body.presence!==true)
     return reject(400,'invalid_input');
    if(!await rate(env,'passkey:recovery:name:'+await sha(body.username.toLowerCase())))
     return reject(429,'rate_limited');
    const verified=await siteverify(request,body,env,origin,fetch,'asc_recover');
    if(verified===null)return reject(503,'verification_unavailable');
    if(!verified)return reject(400,'verification_required');
    const username=body.username.toLowerCase(),digest=await sha(body.code.toLowerCase());
    const account=await db.prepare(`
     SELECT a.id,a.username FROM asc_accounts a
     JOIN asc_account_passkey_recovery_codes r ON r.account_id=a.id
     WHERE a.username=? AND a.password_hash='passkey-only' AND r.code_digest=?
    `).bind(username,digest).first();
    if(!account)return reject(401,'recovery_failed');
    const options=await generateRegistrationOptions({
     rpName:'ArcScriptCenter Account QA',rpID,
     userID:textEncoder.encode(account.id),userName:account.username,userDisplayName:account.username,
     attestationType:'none',timeout:60000,
     supportedAlgorithmIDs:[-7],
     authenticatorSelection:{residentKey:'required',requireResidentKey:true,userVerification:'required'},
    });
    const cookieValue=randomHex(32),hash=await sha(cookieValue);
    await db.prepare('DELETE FROM asc_account_passkey_recovery_flows WHERE expires_at<=?').bind(now).run();
    await db.prepare(`
     INSERT INTO asc_account_passkey_recovery_flows
      (flow_hash,account_id,challenge,recovery_digest,created_at,expires_at)
     VALUES(?,?,?,?,?,?)
    `).bind(hash,account.id,options.challenge,digest,now,now+ttl).run();
    return approve({options},{setFlow:cookieValue});
   }
   if(op==='passkey/login/options'){
    const options=await generateAuthenticationOptions({
     rpID,timeout:60000,userVerification:'required',allowCredentials:[],
    });
    const flow=await startFlow(db,'login',null,null,options.challenge,now);
    return approve({options},{setFlow:flow});
   }
   if(op==='passkey/register/verify'){
    const flow=await consume(db,request,now,'register');
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    let verified;
    try{
     verified=await verifyRegistrationResponse({
      response:body.response,expectedChallenge:flow.challenge,
      expectedOrigin:origin,expectedRPID:rpID,requireUserVerification:true,
     });
    }catch{return reject(400,'passkey_verification_failed',{clearFlow:true})}
    const credential=verified.registrationInfo?.credential;
    if(!verified.verified||!credential||!credentialRE.test(credential.id))
     return reject(400,'passkey_verification_failed',{clearFlow:true});
    const publicKey=Buffer.from(credential.publicKey).toString('base64url');
    if(!publicKey||publicKey.length>2048)return reject(400,'passkey_verification_failed',{clearFlow:true});
    const codes=recoveryCodes(),digests=await Promise.all(codes.map(sha));
    const registration=securityEnabled?
     db.prepare(`INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at)
      SELECT ?,?,?,?,? WHERE NOT EXISTS (SELECT 1 FROM asc_account_moderation_retention
       WHERE subject_digest=? AND expires_at>?) ON CONFLICT(username) DO NOTHING RETURNING id`)
      .bind(flow.proposed_account_id,flow.username,'passkey-only',flow.username,now,
       await moderationDigest(env.ACCOUNT_TOTP_KEY,flow.username),now):
     db.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?) ON CONFLICT(username) DO NOTHING RETURNING id')
      .bind(flow.proposed_account_id,flow.username,'passkey-only',flow.username,now);
    const [account,passkey,...stored]=await db.batch([
     registration,
     db.prepare('INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,counter,transports_json,created_at) SELECT ?,id,?,?,?,? FROM asc_accounts WHERE id=? AND changes()=1 RETURNING credential_id')
      .bind(credential.id,publicKey,credential.counter,limitedTransports(body.response.response.transports),now,flow.proposed_account_id),
     ...digests.map(digest=>db.prepare(`
      INSERT INTO asc_account_passkey_recovery_codes(account_id,code_digest,created_at)
      SELECT ?1,?2,?3 WHERE EXISTS(SELECT 1 FROM asc_account_passkeys WHERE credential_id=?4 AND account_id=?1)
      RETURNING code_digest
     `).bind(flow.proposed_account_id,digest,now,credential.id)),
    ]);
    if(!account.results?.length||!passkey.results?.length||stored.some(x=>!x.results?.length))
     return reject(409,'username_unavailable',{clearFlow:true});
    const row=await db.prepare('SELECT * FROM asc_accounts WHERE id=?').bind(flow.proposed_account_id).first();
    const session=row&&await issueSession(db,row,'web',now,28800);
    if(!session)return reject(503,'session_unavailable',{clearFlow:true});
    // One-time offline recovery codes are shown ONLY in this response.
    return approve({account:accountProfile(row),
     recoveryCodes:codes},{issuedSession:session,clearFlow:true});
   }
   if(op==='passkey/login/verify'){
    if(Object.hasOwn(body,'rememberBrowser')&&(!trustedDevices||typeof body.rememberBrowser!=='boolean'))
     return reject(400,'invalid_input',{clearFlow:true});
    const flow=await consume(db,request,now,'login');
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    const row=await db.prepare('SELECT a.*,p.credential_id,p.public_key_b64url,p.counter,p.transports_json FROM asc_account_passkeys p JOIN asc_accounts a ON a.id=p.account_id WHERE p.credential_id=?')
     .bind(body.response.id).first();
    if(!row)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const handle=body.response.response?.userHandle;
    if(handle!=null){
     if(typeof handle!=='string'||Buffer.from(handle,'base64url').toString('utf8')!==row.id)
      return reject(401,'passkey_verification_failed',{clearFlow:true});
    }
    let verified;
    try{
     verified=await verifyAuthenticationResponse({
      response:body.response,expectedChallenge:flow.challenge,
      expectedOrigin:origin,expectedRPID:rpID,requireUserVerification:true,
      credential:{
       id:row.credential_id,publicKey:new Uint8Array(Buffer.from(row.public_key_b64url,'base64url')),
       counter:row.counter,transports:JSON.parse(row.transports_json),
      },
     });
    }catch{return reject(401,'passkey_verification_failed',{clearFlow:true})}
    if(!verified.verified)return reject(401,'passkey_verification_failed',{clearFlow:true});
    const updated=await db.prepare('UPDATE asc_account_passkeys SET counter=?,last_used_at=? WHERE credential_id=? AND counter=? RETURNING credential_id')
     .bind(verified.authenticationInfo.newCounter,now,row.credential_id,row.counter).first();
    if(!updated)return reject(409,'retry',{clearFlow:true});
    if(securityEnabled){
     const pending=await deletionStatus(db,row.id);
     if(pending){
      if(pending.delete_after<=clock())return reject(401,'passkey_verification_failed',{clearSession:true,clearFlow:true});
      const next=await securityChallenge(db,row,{action:'cancel_deletion'},clock());
      if(!next)return reject(409,'retry',{clearFlow:true});
      return approve({deletion:{scheduledAt:pending.scheduled_at,deleteAfter:pending.delete_after},options:next.options},
       {clearSession:true,setFlow:next.cookie,trustCookie:trustedDevices?deviceCookie():undefined});
     }
    }
    const session=await issueSession(db,row,'web',now,28800);
    if(!session)return reject(503,'session_unavailable',{clearFlow:true});
    const trust=trustedDevices?await rememberBrowser(db,request,row,session,clock(),body.rememberBrowser===true):null;
    return approve({account:accountProfile(row),canModerate:mayModerate(row,env),canReviewFeedback:mayReviewFeedback(row,env),canReviewProfiles:mayReviewProfiles(row,env),
     ...(trust?{browserRemembered:trust.remembered}:{})},
     {issuedSession:session,clearFlow:true,trustCookie:trust?.cookie});
   }
   if(op==='passkey/recovery/verify'){
    const token=readFlowCookie(request);
    if(!token||!/^[0-9a-f]{64}$/.test(token))
     return reject(410,'challenge_expired',{clearFlow:true});
    const flow=await db.prepare(`
     DELETE FROM asc_account_passkey_recovery_flows
     WHERE flow_hash=? AND expires_at>? RETURNING *
    `).bind(await sha(token),now).first();
    if(!flow)return reject(410,'challenge_expired',{clearFlow:true});
    if(!validResponse(body.response))return reject(400,'invalid_input',{clearFlow:true});
    let result;
    try{
     result=await verifyRegistrationResponse({
      response:body.response,expectedChallenge:flow.challenge,
      expectedOrigin:origin,expectedRPID:rpID,requireUserVerification:true,
     });
    }catch{return reject(400,'passkey_verification_failed',{clearFlow:true})}
    const credential=result.registrationInfo?.credential;
    if(!result.verified||!credential||!credentialRE.test(credential.id))
     return reject(400,'passkey_verification_failed',{clearFlow:true});
    const publicKey=Buffer.from(credential.publicKey).toString('base64url');
    if(!publicKey||publicKey.length>2048)return reject(400,'passkey_verification_failed',{clearFlow:true});
    // A successful recovery replaces old credentials, revokes sessions, and rotates
    // every remaining recovery code. No old credential can sign in afterward.
    const codes=recoveryCodes(),digests=await Promise.all(codes.map(sha));
    const [used,added,oldKeys,oldCodes,...reset]=await db.batch([
     db.prepare(`DELETE FROM asc_account_passkey_recovery_codes
      WHERE account_id=? AND code_digest=? RETURNING code_digest`)
      .bind(flow.account_id,flow.recovery_digest),
     db.prepare(`INSERT INTO asc_account_passkeys
      (credential_id,account_id,public_key_b64url,counter,transports_json,created_at)
      SELECT ?1,?2,?3,?4,?5,?6 WHERE changes()=1 RETURNING credential_id`)
      .bind(credential.id,flow.account_id,publicKey,credential.counter,
       limitedTransports(body.response.response.transports),now),
     db.prepare(`DELETE FROM asc_account_passkeys
      WHERE account_id=?1 AND credential_id<>?2
      AND EXISTS(SELECT 1 FROM asc_account_passkeys WHERE account_id=?1 AND credential_id=?2)`)
      .bind(flow.account_id,credential.id),
     db.prepare(`DELETE FROM asc_account_passkey_recovery_codes
      WHERE account_id=?1 AND EXISTS(SELECT 1 FROM asc_account_passkeys
       WHERE credential_id=?2 AND account_id=?1)`).bind(flow.account_id,credential.id),
     ...digests.map(digest=>db.prepare(`
      INSERT INTO asc_account_passkey_recovery_codes(account_id,code_digest,created_at)
      SELECT ?1,?2,?3 WHERE EXISTS(SELECT 1 FROM asc_account_passkeys
       WHERE credential_id=?4 AND account_id=?1) RETURNING code_digest
     `).bind(flow.account_id,digest,now,credential.id)),
     db.prepare(`UPDATE asc_account_sessions SET revoked_at=?1
      WHERE account_id=?2 AND EXISTS(SELECT 1 FROM asc_account_passkeys
       WHERE credential_id=?3 AND account_id=?2)`)
      .bind(now,flow.account_id,credential.id),
     db.prepare(`UPDATE asc_accounts SET epoch=epoch+1
      WHERE id=?1 AND EXISTS(SELECT 1 FROM asc_account_passkeys
       WHERE credential_id=?2 AND account_id=?1)`)
      .bind(flow.account_id,credential.id),
    ]);
    if(!used.results?.length||!added.results?.length||
       reset.slice(0,digests.length).some(x=>!x.results?.length))
     return reject(409,'recovery_failed',{clearFlow:true});
    const account=await db.prepare('SELECT * FROM asc_accounts WHERE id=?')
     .bind(flow.account_id).first();
    const session=account&&await issueSession(db,account,'web',now,28800);
    if(!session)return reject(503,'session_unavailable',{clearFlow:true});
    return approve({account:accountProfile(account),canModerate:mayModerate(account,env),canReviewFeedback:mayReviewFeedback(account,env),canReviewProfiles:mayReviewProfiles(account,env),
     recoveryCodes:codes},{issuedSession:session,clearFlow:true,trustCookie:trustedDevices?deviceCookie():undefined});
   }
   return reject(404,'not_found');
  },
 };
}
