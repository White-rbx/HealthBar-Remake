import {randomHex,sha} from './security.mjs';

const graceSeconds=30*86400;
const moderationSeconds=30*86400;
export const accountSecurityEnabled=env=>env.ASC_ACCOUNT_MODE==='isolated-qa'&&
 env.ASC_ACCOUNT_AUTH_MODE==='passkey'&&env.ASC_ACCOUNT_SECURITY==='isolated-qa-enabled';
export const newRecoveryCodes=()=>Array.from({length:8},()=>randomHex(16));
const credentialPattern=/^[A-Za-z0-9_-]{8,2048}$/;

export function parseSecurityAction(body){
 const keys=Object.keys(body);
 switch(body.action){
  case 'rotate_recovery':
  case 'sign_out_all':
   return keys.length===1?{action:body.action}:null;
  case 'delete_account':
   return keys.length===2&&body.confirmation==='DELETE'?{action:body.action}:null;
  case 'rename_passkey': {
   const label=typeof body.label==='string'?body.label.normalize('NFC').trim():'';
   return keys.length===3&&typeof body.id==='string'&&credentialPattern.test(body.id)&&label&&Array.from(label).length<=40&&
    !/[\p{C}]/u.test(label)?{action:body.action,id:body.id,label}:null;
  }
  case 'remove_passkey':
   return keys.length===2&&typeof body.id==='string'&&credentialPattern.test(body.id)?{action:body.action,id:body.id}:null;
  default:return null;
 }
}
const liveWeb=`EXISTS (SELECT 1 FROM asc_account_sessions s WHERE s.id=? AND s.account_id=? AND s.scope='web'
 AND s.revoked_at IS NULL AND s.expires_at>?)`;
const currentCredential=`EXISTS (SELECT 1 FROM asc_account_passkeys p WHERE p.credential_id=? AND p.account_id=?)`;

export async function listPasskeys(db,account){
 const r=await db.prepare(`SELECT p.credential_id,l.label,p.created_at,p.last_used_at
  FROM asc_account_passkeys p LEFT JOIN asc_account_passkey_labels l ON l.credential_id=p.credential_id
  WHERE p.account_id=? ORDER BY p.created_at,p.credential_id`).bind(account.id).all();
 return (r.results||[]).map(({credential_id,label,created_at,last_used_at})=>({
  id:credential_id,label:label||'Passkey',createdAt:created_at,lastUsedAt:last_used_at,
 }));
}

export async function executeSecurityAction(db,account,flow,credential,now){
 const data=JSON.parse(flow.payload);
 const owner=[account.id,flow.epoch,account.session_id,account.id,now,credential,account.id];
 const active=`EXISTS(SELECT 1 FROM asc_accounts WHERE id=? AND epoch=?)
  AND ${liveWeb} AND ${currentCredential}`;
 if(data.action==='delete_account'){
  const result=await db.prepare(`INSERT INTO asc_account_deletions(account_id,scheduled_at,delete_after)
   SELECT ?,?,? WHERE ${active} ON CONFLICT(account_id) DO NOTHING RETURNING delete_after`)
   .bind(account.id,now,now+graceSeconds,...owner).first();
  return result?{deleteAfter:result.delete_after,signedOut:true}:null;
 }
 if(data.action==='sign_out_all'){
  const [changed]=await db.batch([
   db.prepare(`UPDATE asc_accounts SET epoch=epoch+1 WHERE id=? AND ${active} RETURNING id`).bind(account.id,...owner),
   db.prepare('UPDATE asc_account_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL AND changes()=1').bind(now,account.id),
  ]);
  return changed.results?.length?{signedOut:true}:null;
 }
 if(data.action==='rename_passkey'){
  const row=await db.prepare(`INSERT INTO asc_account_passkey_labels(credential_id,label)
   SELECT credential_id,? FROM asc_account_passkeys WHERE account_id=? AND credential_id=? AND ${active}
   ON CONFLICT(credential_id) DO UPDATE SET label=excluded.label RETURNING credential_id`)
   .bind(data.label,account.id,data.id,...owner).first();
  return row?{}:null;
 }
 if(data.action==='remove_passkey'){
  const row=await db.prepare(`DELETE FROM asc_account_passkeys WHERE account_id=? AND credential_id=?
   AND (SELECT COUNT(*) FROM asc_account_passkeys WHERE account_id=?)>1 AND ${active} RETURNING credential_id`)
   .bind(account.id,data.id,account.id,...owner).first();
  return row?{}:null;
 }
 if(data.action!=='rotate_recovery')return null;
 const codes=newRecoveryCodes(),digests=await Promise.all(codes.map(sha));
 const guard=`EXISTS (SELECT 1 FROM asc_account_passkey_recovery_codes WHERE account_id=? AND code_digest=?)`;
 const inserted=[account.id,digests[0]];
 const [changed]=await db.batch([
  db.prepare(`INSERT INTO asc_account_passkey_recovery_codes(account_id,code_digest,created_at)
   SELECT ?,value,? FROM json_each(?) WHERE ${active} RETURNING code_digest`)
   .bind(account.id,now,JSON.stringify(digests),...owner),
  db.prepare(`DELETE FROM asc_account_passkey_recovery_codes WHERE account_id=? AND ${guard}
   AND code_digest NOT IN (SELECT value FROM json_each(?))`).bind(account.id,...inserted,JSON.stringify(digests)),
  db.prepare(`DELETE FROM asc_account_passkey_recovery_flows WHERE account_id=? AND ${guard}`).bind(account.id,...inserted),
  db.prepare(`UPDATE asc_accounts SET epoch=epoch+1 WHERE id=? AND ${guard}`).bind(account.id,...inserted),
 ]);
 return changed.results?.length===codes.length?{recoveryCodes:codes}:null;
}

export const deletionStatus=(db,accountId)=>db.prepare(
 'SELECT scheduled_at,delete_after FROM asc_account_deletions WHERE account_id=?'
).bind(accountId).first();

export async function cancelDeletion(db,flow,credential,now){
 const [result]=await db.batch([
  db.prepare(`DELETE FROM asc_account_deletions WHERE account_id=? AND delete_after>?
   AND EXISTS (SELECT 1 FROM asc_accounts a WHERE a.id=? AND a.epoch=?)
   AND ${currentCredential} RETURNING account_id`)
   .bind(flow.account_id,now,flow.account_id,flow.epoch,credential,flow.account_id),
  db.prepare('UPDATE asc_accounts SET epoch=epoch+1 WHERE id=? AND changes()=1').bind(flow.account_id),
  db.prepare('DELETE FROM asc_account_security_flows WHERE account_id=? AND session_id IS NULL AND changes()=1')
   .bind(flow.account_id),
 ]);
 return Boolean(result.results?.length);
}

export async function moderationDigest(secret,username){
 const encoder=new TextEncoder();
 const key=await crypto.subtle.importKey('raw',encoder.encode(secret),{name:'HMAC',hash:'SHA-256'},false,['sign']);
 const signature=await crypto.subtle.sign('HMAC',key,encoder.encode('asc-deleted-sanction-v1:'+username.toLowerCase()));
 return [...new Uint8Array(signature)].map(x=>x.toString(16).padStart(2,'0')).join('');
}
export async function purgeExpiredAccounts(db,secret,now){
 if(typeof secret!=='string'||secret.length<32)throw Error('Isolated account cleanup binding missing');
 const due=await db.prepare(`SELECT a.id,a.username,a.status FROM asc_account_deletions d
  JOIN asc_accounts a ON a.id=d.account_id WHERE d.delete_after<=? ORDER BY d.delete_after LIMIT 20`).bind(now).all();
 for(const a of due.results||[]){
  const retained=await moderationDigest(secret,a.username);
  await db.batch([
   db.prepare(`INSERT INTO asc_account_moderation_retention(subject_digest,status,expires_at)
    SELECT ?,a.status,? FROM asc_accounts a JOIN asc_account_deletions d ON d.account_id=a.id
    WHERE a.id=? AND a.status IN ('restricted_mode','banned') AND d.delete_after<=?
    ON CONFLICT(subject_digest) DO UPDATE SET status=excluded.status,expires_at=excluded.expires_at`)
    .bind(retained,now+moderationSeconds,a.id,now),
   db.prepare(`DELETE FROM asc_accounts WHERE id=? AND EXISTS (SELECT 1 FROM asc_account_deletions
    WHERE account_id=? AND delete_after<=?)`).bind(a.id,a.id,now),
  ]);
 }
 await db.prepare('DELETE FROM asc_account_moderation_retention WHERE expires_at<=?').bind(now).run();
 await db.prepare('DELETE FROM asc_account_security_flows WHERE expires_at<=?').bind(now).run();
}
