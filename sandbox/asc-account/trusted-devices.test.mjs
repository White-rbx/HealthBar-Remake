import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {randomHex,sha} from './security.mjs';
import {cancelDeletion,executeSecurityAction,purgeExpiredAccounts} from './account-security.mjs';
import {changeTrustedDevices,listTrustedDevices,purgeExpiredDevices,rememberBrowser,requireFreshPairing,restoreBrowser,trustedDevicesEnabled} from './trusted-devices.mjs';

const flag={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ASC_ACCOUNT_SECURITY:'isolated-qa-enabled',
 ASC_ACCOUNT_TRUSTED_DEVICES:'isolated-qa-enabled'};
const valid='https://qa.invalid/';
function request(cookie=''){
 return new Request(valid,{headers:{Cookie:cookie.split(';')[0],'User-Agent':'Synthetic Chrome/100'}});
}
const epoch=1_800_000_000;
async function fixture(t){
 const sql=new DatabaseSync(':memory:');
 t.after(()=>sql.close());
 sql.exec('PRAGMA foreign_keys=ON');
 const migrations=['unified_account','passkey','passkey_recovery','passkey_backup',
  'passkey_account_actions','eslogin_gateway_budget','achievements','achievement_activity','leaderboard_visibility',
  'profile_bio_draft','profile_review','profile_review_actions','shared_profiles','account_security','trusted_devices'];
 for(const name of [...migrations,'trusted_devices'])
  sql.exec(readFileSync(new URL('../../migrations/asc_'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const db={prepare(query){return {bind(...args){return {
  first:async()=>sql.prepare(query).get(...args)||null,
  all:async()=>({results:sql.prepare(query).all(...args)}),
  run:async()=>sql.prepare(query).run(...args),
  execute(){const stmt=sql.prepare(query);return stmt.columns().length?{results:stmt.all(...args)}:stmt.run(...args);},
 };}};},async batch(ops){
  sql.exec('BEGIN IMMEDIATE');
  try{const results=ops.map(op=>op.execute());sql.exec('COMMIT');return results;}
  catch(error){sql.exec('ROLLBACK');throw error;}
 }};
 const install=async(id)=>{
  sql.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,'synthetic','Fixture',?)").run(id,id,epoch);
  sql.prepare("INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,created_at) VALUES(?,?,'fixture',?)").run('credential-'+id,id,epoch);
  const token=randomHex(32),sessionID='session-'+id;
  sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)")
   .run(sessionID,id,await sha(token),epoch,epoch+28800);
  return {id,status:'normal',epoch:0,session_id:sessionID,token};
 };
 const a=await install('alpha'),b=await install('bravo');
 return {sql,db,a,b};
}

test('Trusted browser opt-in, account isolation, cookie spoof rejection and atomic rotation',async t=>{
 const {sql,db,a,b}=await fixture(t);
 assert.equal(trustedDevicesEnabled(flag),true);
 assert.equal(trustedDevicesEnabled({...flag,ASC_ACCOUNT_MODE:'production'}),false);
 assert.equal(trustedDevicesEnabled({...flag,ASC_ACCOUNT_TRUSTED_DEVICES:''}),false);
 const register=(owner,input=request(),consent=true)=>rememberBrowser(db,input,owner,owner.token,epoch,consent);
 assert.equal((await register(a,request(),false)).remembered,false);
 assert.deepEqual(await listTrustedDevices(db,a,request(),epoch),[]);
 const initial=await register(a);
 assert.match(initial.cookie,/^__Host-ascqa-device=[a-f0-9]{32}\.[a-f0-9]{64}; Path=\/; Secure; HttpOnly; SameSite=Strict; Max-Age=2592000$/);
 const [row]=await listTrustedDevices(db,a,request(initial.cookie),epoch);
 assert.equal(row.current,true);
 assert.equal(row.browser,'Chrome');
 assert.match(row.maskedId,/^••••[a-f0-9]{6}$/);
 assert.deepEqual(await listTrustedDevices(db,b,request(initial.cookie),epoch),[]);
 assert.equal((await register(a)).remembered,false,'a session cannot create a second registration');
 assert.equal(await restoreBrowser(db,request(initial.cookie),epoch),null,'active web session cannot be replaced by trust');
 const expired=epoch+28801;
 const deviceID=initial.cookie.split('=')[1].split('.')[0];
 assert.equal(await restoreBrowser(db,request('__Host-ascqa-device='+deviceID),expired),null);
 assert.equal(await restoreBrowser(db,request('__Host-ascqa-device='+deviceID+'.'+randomHex(32)),expired),null);
 assert.equal(await restoreBrowser(db,request(initial.cookie),epoch+2592000),null);
 const parallel=await Promise.all(Array.from({length:4},()=>restoreBrowser(db,request(initial.cookie),expired)));
 assert.equal(parallel.filter(Boolean).length,1);
 const [restored]=parallel.filter(Boolean);
 assert.notEqual(restored.cookie,initial.cookie);
 assert.equal(restored.maxAge,28800);
 assert.equal(await restoreBrowser(db,request(initial.cookie),expired+28800),null);
 const match=sql.prepare("SELECT id FROM asc_account_sessions WHERE digest=?").get(await sha(restored.session));
 assert.equal(await requireFreshPairing(db,match.id),true);
 sql.prepare("INSERT INTO asc_account_pairings(code,digest,expires_at,label) VALUES('AABBCCDDEEFF','fixture',?,'Fixture')").run(expired+300);
 assert.equal(sql.prepare("UPDATE asc_account_pairings SET account_id=?,authorizing_session_id=? WHERE code='AABBCCDDEEFF'")
  .run(a.id,match.id).changes,0,'D1 also denies the assignment if Edge v16 runs');
 const action={action:'revoke_trusted_device',id:row.id};
 const proof=payload=>({epoch:0,payload:JSON.stringify(payload)});
 assert.equal(await changeTrustedDevices(db,b,proof(action),'credential-bravo',epoch,request()),null);
 assert.deepEqual(await changeTrustedDevices(db,{...a,session_id:match.id},proof({action:'forget_this_browser'}),'credential-alpha',expired,request(restored.cookie)),
  {clearDevice:true,signedOut:true});
 assert.equal(await restoreBrowser(db,request(restored.cookie),expired+28801),null);
 assert.notEqual(sql.prepare('SELECT revoked_at FROM asc_account_sessions WHERE id=?').get(match.id).revoked_at,null);
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
});

test('Trust follows session revocation, account restrictions, recovery, and deletion lifecycle',async t=>{
 const {sql,db,a,b}=await fixture(t);
 let sequence=0;
 const count=owner=>sql.prepare('SELECT COUNT(*) AS n FROM asc_account_trusted_devices WHERE account_id=?').get(owner.id).n;
 async function fresh(owner){
  const token=randomHex(32),session_id='new-'+(++sequence);
  sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)")
   .run(session_id,owner.id,await sha(token),epoch,epoch+28800);
  const row=sql.prepare('SELECT epoch,status FROM asc_accounts WHERE id=?').get(owner.id);
  const current={id:owner.id,...row,token,session_id};
  return {current,...await rememberBrowser(db,request(),current,token,epoch,true)};
 }
 const apply=(owner,data)=>executeSecurityAction(db,owner,{epoch:owner.epoch,payload:JSON.stringify(data)},'credential-'+owner.id,epoch);
 await fresh(a);const linked=await fresh(a);
 assert.equal(count(a),2);
 sql.prepare('UPDATE asc_account_sessions SET revoked_at=? WHERE id=?').run(epoch+1,linked.current.session_id);
 assert.equal(count(a),1);
 const other=await fresh(b);
 sql.prepare("UPDATE asc_accounts SET status='restricted_mode' WHERE id=?").run(b.id);
 assert.equal(count(b),0);
 assert.equal(await restoreBrowser(db,request(other.cookie),epoch+28801),null);
 assert.equal((await fresh(b)).remembered,false);
 await fresh(a);
 const current=await fresh(a);
 const revokeAll={epoch:0,payload:JSON.stringify({action:'revoke_all_trusted_devices'})};
 assert.deepEqual(await changeTrustedDevices(db,current.current,revokeAll,'credential-alpha',epoch,request(current.cookie)),
  {clearDevice:true,signedOut:true});
 assert.equal(count(a),0);
 const expiredRegistration=await fresh(a);
 assert.equal(count(a),1);
 await purgeExpiredDevices(db,epoch+2592000);
 assert.equal(count(a),0);
 assert.equal(await restoreBrowser(db,request(expiredRegistration.cookie),epoch+2592001),null);
 const rotated=await fresh(a);
 assert.equal((await apply(rotated.current,{action:'rotate_recovery'})).recoveryCodes.length,8);
 assert.equal(count(a),0);
 const recovering=await fresh(a);
 // This is the epoch transition made by the existing verified recovery transaction.
 sql.prepare('UPDATE asc_accounts SET epoch=epoch+1 WHERE id=?').run(a.id);
 assert.equal(count(a),0);
 assert.equal(await restoreBrowser(db,request(recovering.cookie),epoch+28801),null);
 const signOut=await fresh(a);
 assert.equal((await apply(signOut.current,{action:'sign_out_all'})).signedOut,true);
 assert.equal(count(a),0);
 const deleting=await fresh(a);
 assert.equal((await apply(deleting.current,{action:'delete_account',confirmation:'DELETE'})).signedOut,true);
 assert.equal(count(a),0);
 assert.equal(await restoreBrowser(db,request(deleting.cookie),epoch+28801),null);
 assert.equal(await cancelDeletion(db,{account_id:a.id,epoch:deleting.current.epoch+1},'credential-alpha',epoch+60),true);
 assert.equal(count(a),0);
 assert.equal(await restoreBrowser(db,request(deleting.cookie),epoch+28801),null);
 const final=await fresh(a);
 await apply(final.current,{action:'delete_account',confirmation:'DELETE'});
 await purgeExpiredAccounts(db,'f'.repeat(64),epoch+2592000);
 assert.equal(sql.prepare('SELECT 1 FROM asc_accounts WHERE id=?').get(a.id),undefined);
 assert.equal(count(a),0);
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
 assert.equal(sql.prepare('PRAGMA quick_check').get().quick_check,'ok');
});
