import {accountSecurityEnabled} from './account-security.mjs';
import {randomHex,sha} from './security.mjs';

const name='__Host-ascqa-device';
const ttl=30*86400;
const webTTL=28800;
const isID=id=>typeof id==='string'&&/^[a-f0-9]{32}$/.test(id);
export const trustedDevicesEnabled=env=>accountSecurityEnabled(env)&&env.ASC_ACCOUNT_TRUSTED_DEVICES==='isolated-qa-enabled';
export const deviceCookie=(value='',age=0)=>name+'='+value+'; Path=/; Secure; HttpOnly; SameSite=Strict; Max-Age='+age;
function readDeviceCookie(request){
 const cookies=(request.headers.get('Cookie')||'').split(';').map(v=>v.trim()).filter(v=>v.startsWith(name+'='));
 const value=cookies.length===1?cookies[0].slice(name.length+1):'';
 return /^([a-f0-9]{32})\.([a-f0-9]{64})$/.exec(value);
}
async function deviceDigest(request){
 const cookie=readDeviceCookie(request);
 return cookie?sha(cookie[0]):null;
}
function browserName(request){
 const agent=request.headers.get('User-Agent')||'';
 if(/Edg(?:A|iOS)?\//.test(agent))return 'Edge';
 if(/Firefox\/|FxiOS\//.test(agent))return 'Firefox';
 if(/Chrome\/|CriOS\//.test(agent))return 'Chrome';
 if(/Version\/[^ ]+ .*Safari\//.test(agent))return 'Safari';
 return 'Browser';
}
const eligible=`a.status='normal' AND NOT EXISTS (SELECT 1 FROM asc_account_deletions WHERE account_id=a.id)`;

export async function rememberBrowser(db,request,account,session,now,consent){
 const id=readDeviceCookie(request)?.[1];
 const previous=await deviceDigest(request);
 const clear=()=>deviceCookie();
 if(!consent||account.status!=='normal'){
  if(previous)await db.prepare('DELETE FROM asc_account_trusted_devices WHERE account_id=? AND secret_digest=?')
   .bind(account.id,previous).run();
  return {cookie:clear(),remembered:false};
 }
 const secret=randomHex(32);
 const registrationID=id||randomHex(16);
 const value=registrationID+'.'+secret;
 const [sessionDigest,digest]=await Promise.all([sha(session),sha(value)]);
 const attached=await db.prepare(`WITH current_session AS (
  SELECT s.id FROM asc_account_sessions s JOIN asc_accounts a ON a.id=s.account_id
  WHERE s.account_id=?1 AND s.digest=?2 AND s.scope='web' AND s.revoked_at IS NULL
  AND s.expires_at>?3 AND a.epoch=?4 AND ${eligible}
 ) UPDATE asc_account_trusted_devices
 SET session_id=(SELECT id FROM current_session),secret_digest=?5,last_active=?3,restored=0
 WHERE account_id=?1 AND secret_digest=?6 AND expires_at>?3 AND EXISTS(SELECT 1 FROM current_session)
 RETURNING expires_at`).bind(account.id,sessionDigest,now,account.epoch,digest,previous).first();
 if(attached)return {cookie:deviceCookie(value,attached.expires_at-now),remembered:true};
 const browser=browserName(request);
 const newID=randomHex(16),newValue=newID+'.'+secret;
 const created=await db.prepare(`INSERT INTO asc_account_trusted_devices
  (id,account_id,session_id,secret_digest,label,browser,registered_at,last_active,expires_at)
  SELECT ?1,a.id,s.id,?2,?3,?3,?4,?4,?5 FROM asc_account_sessions s JOIN asc_accounts a ON a.id=s.account_id
  WHERE s.digest=?6 AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>?4
  AND a.id=?7 AND a.epoch=?8 AND ${eligible}
  AND NOT EXISTS(SELECT 1 FROM asc_account_trusted_devices WHERE account_id=a.id AND id=?9 AND expires_at>?4)
  AND (SELECT COUNT(*) FROM asc_account_trusted_devices WHERE account_id=a.id AND expires_at>?4)<12
  ON CONFLICT DO NOTHING RETURNING id`).bind(newID,await sha(newValue),browser,now,now+ttl,sessionDigest,account.id,account.epoch,id??null).first();
 return created?{cookie:deviceCookie(newValue,ttl),remembered:true}:{remembered:false};
}

export async function restoreBrowser(db,request,now){
 const incoming=readDeviceCookie(request);
 if(!incoming)return null;
 const previous=await sha(incoming[0]);
 const session=randomHex(32),next=randomHex(32),sessionID=crypto.randomUUID();
 const value=incoming[1]+'.'+next;
 const [sessionDigest,nextDigest]=await Promise.all([sha(session),sha(value)]);
 const [issued,changed]=await db.batch([
  db.prepare(`INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,last_seen,expires_at)
   SELECT ?1,a.id,?2,'web',?3,?3,MIN(d.expires_at,?4) FROM asc_account_trusted_devices d
   JOIN asc_accounts a ON a.id=d.account_id JOIN asc_account_sessions s ON s.id=d.session_id AND s.account_id=a.id
   WHERE d.secret_digest=?5 AND d.expires_at>?3 AND s.scope='web' AND s.revoked_at IS NULL
   AND s.expires_at<=?3 AND ${eligible} RETURNING expires_at`)
   .bind(sessionID,sessionDigest,now,now+webTTL,previous),
  db.prepare(`UPDATE asc_account_trusted_devices SET session_id=?1,secret_digest=?2,last_active=?3,restored=1
   WHERE secret_digest=?4 AND EXISTS(SELECT 1 FROM asc_account_sessions WHERE id=?1) RETURNING expires_at`)
   .bind(sessionID,nextDigest,now,previous),
 ]);
 const trust=changed.results?.[0],valid=issued.results?.[0];
 return trust&&valid?{session,cookie:deviceCookie(value,trust.expires_at-now),maxAge:valid.expires_at-now}:null;
}

export const touchTrustedDevice=(db,account,now)=>db.prepare(`UPDATE asc_account_trusted_devices SET last_active=?
 WHERE account_id=? AND session_id=? AND last_active<=? AND expires_at>?`)
 .bind(now,account.id,account.session_id,now-300,now).run();

export async function listTrustedDevices(db,account,request,now){
 const digest=await deviceDigest(request);
 const result=await db.prepare(`SELECT id,label,browser,registered_at AS registeredAt,
  last_active AS lastActive,expires_at AS expiresAt,COALESCE(secret_digest=?1,0) AS current
  FROM asc_account_trusted_devices WHERE account_id=?2 AND expires_at>?3 ORDER BY last_active DESC,id`)
  .bind(digest,account.id,now).all();
 return (result.results||[]).map(d=>({...d,maskedId:'••••'+d.id.slice(-6),current:d.current===1}));
}
export async function requireFreshPairing(db,sessionID){
 return Boolean(await db.prepare('SELECT 1 FROM asc_account_trusted_devices WHERE session_id=? AND restored=1').bind(sessionID).first());
}

export function readDeviceAction(body){
 const n=Object.keys(body).length;
 if(body.action==='revoke_all_trusted_devices'||body.action==='forget_this_browser')
  return n===1?{action:body.action}:null;
 if(!isID(body.id))return null;
 if(body.action==='revoke_trusted_device'&&n===2)return {action:body.action,id:body.id};
 if(body.action!=='rename_trusted_device'||n!==3||typeof body.label!=='string')return null;
 const label=body.label.normalize('NFC').trim();
 return label&&Array.from(label).length<=40&&!/[\p{C}]/u.test(label)?{action:body.action,id:body.id,label}:null;
}

export async function changeTrustedDevices(db,account,flow,credential,now,request){
 const action=readDeviceAction(JSON.parse(flow.payload));
 if(!action)return null;
 const active=`EXISTS (
  SELECT 1 FROM asc_accounts a JOIN asc_account_sessions s ON s.account_id=a.id
  JOIN asc_account_passkeys p ON p.account_id=a.id WHERE a.id=? AND a.epoch=?
  AND s.id=? AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>? AND p.credential_id=?
  AND NOT EXISTS (SELECT 1 FROM asc_account_deletions WHERE account_id=a.id))`;
 const guard=[account.id,flow.epoch,account.session_id,now,credential];
 const digest=await deviceDigest(request);
 if(action.action==='rename_trusted_device'){
  const changed=await db.prepare(`UPDATE asc_account_trusted_devices SET label=?
   WHERE id=? AND account_id=? AND expires_at>? AND ${active} RETURNING id`)
   .bind(action.label,action.id,account.id,now,...guard).first();
  return changed?{}:null;
 }
 if(action.action==='forget_this_browser'){
  const removed=await db.prepare(`DELETE FROM asc_account_trusted_devices WHERE account_id=? AND secret_digest=?
   AND ${active} RETURNING session_id,restored`).bind(account.id,digest,...guard).first();
  return removed?{clearDevice:true,signedOut:removed.session_id===account.session_id&&removed.restored===1}:null;
 }
 const all=action.action==='revoke_all_trusted_devices';
 const target=all?null:await db.prepare('SELECT secret_digest FROM asc_account_trusted_devices WHERE account_id=? AND id=?')
  .bind(account.id,action.id).first();
 // Revoking a linked session removes its registration in the same SQL statement.
 const changed=await db.prepare(`UPDATE asc_account_sessions SET revoked_at=? WHERE revoked_at IS NULL
  AND ${active} AND id IN (SELECT session_id FROM asc_account_trusted_devices WHERE account_id=? AND (? IS NULL OR id=?))
  RETURNING id`).bind(now,...guard,account.id,action.id??null,action.id??null).all();
 const sessions=changed.results||[];
 return sessions.length?{clearDevice:all||target?.secret_digest===digest,
  signedOut:sessions.some(s=>s.id===account.session_id)}:null;
}

export const purgeExpiredDevices=(db,now)=>db.prepare(`DELETE FROM asc_account_trusted_devices
 WHERE id IN (SELECT id FROM asc_account_trusted_devices WHERE expires_at<=? ORDER BY expires_at LIMIT 500)`).bind(now).run();
