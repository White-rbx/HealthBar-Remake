import test from 'node:test';
import assert from 'node:assert/strict';
import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {cancelDeletion,executeSecurityAction,listPasskeys,moderationDigest,parseSecurityAction,purgeExpiredAccounts} from './account-security.mjs';

test('pending deletion revokes access, can be cancelled once, and purges only accounts past their deadline',async()=>{
 const sql=new DatabaseSync(':memory:');
 sql.exec('PRAGMA foreign_keys=ON');
 for(const migration of ['unified_account','passkey','passkey_recovery','passkey_backup',
  'passkey_account_actions','eslogin_gateway_budget','achievements','achievement_activity','leaderboard_visibility',
  'profile_bio_draft','profile_review','profile_review_actions','shared_profiles','account_security']){
  sql.exec(readFileSync(new URL('../../migrations/asc_'+migration+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={prepare(query){return {bind(...args){return {
  first:async()=>sql.prepare(query).get(...args)||null,
  all:async()=>({results:sql.prepare(query).all(...args)}),
  run:async()=>sql.prepare(query).run(...args),
  execute(){const stmt=sql.prepare(query);return stmt.columns().length?{results:stmt.all(...args)}:stmt.run(...args);},
 };}};},async batch(ops){
  sql.exec('BEGIN IMMEDIATE');
  try{const rows=ops.map(op=>op.execute());sql.exec('COMMIT');return rows;}
  catch(error){sql.exec('ROLLBACK');throw error;}
 }};
 const now=100, end=now+30*86400, secret='a'.repeat(64);
 const install=(id,status)=>{
  sql.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,status,created_at) VALUES(?,?,?,'Fixture',?,1)").run(id,id,'synthetic',status);
  sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,9999999)").run('web-'+id,id,'digest-'+id);
  sql.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'loader',1,9999999)").run('loader-'+id,id,'loader-digest-'+id);
  sql.prepare("INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,created_at) VALUES(?,?,?,1)").run('credential-'+id,id,'fixture');
  sql.prepare("INSERT INTO asc_account_passkey_recovery_codes VALUES(?,?,1)").run(id,'c'.repeat(64));
  return {id,session_id:'web-'+id};
 };
 const a=install('a','restricted_mode'),other=install('other','normal'),expired=install('expired','normal');
 const n=table=>sql.prepare('SELECT COUNT(*) AS n FROM '+table).get().n;
 const action=(owner,type,time=now,epoch=0,extra={})=>executeSecurityAction(db,owner,{epoch,payload:JSON.stringify({action:type,...extra})},'credential-'+owner.id,time);
 const getEpoch=id=>sql.prepare('SELECT epoch FROM asc_accounts WHERE id=?').get(id).epoch;
 assert.equal(parseSecurityAction({action:'delete_account',confirmation:'delete'}),null);
 assert.equal(parseSecurityAction({action:'delete_account',confirmation:'DELETE',accountId:'other'}),null);
 assert.equal(await action(a,'remove_passkey',now,0,{id:'credential-a'}),null);
 sql.prepare("INSERT INTO asc_account_passkeys(credential_id,account_id,public_key_b64url,created_at) VALUES('backup-credential','a','fixture',2)").run();
 assert.deepEqual(await action(a,'remove_passkey',now,0,{id:'backup-credential'}),{});
 assert.equal(await action(a,'rename_passkey',now,0,{id:'credential-other',label:'Foreign'}),null);
 assert.deepEqual(await action(a,'rename_passkey',now,0,{id:'credential-a',label:'Owner phone'}),{});
 assert.deepEqual((await listPasskeys(db,a))[0],{id:'credential-a',label:'Owner phone',createdAt:1,lastUsedAt:null});
 const rotations=await Promise.all([action(a,'rotate_recovery'),action(a,'rotate_recovery')]);
 assert.equal(rotations.filter(Boolean).length,1);
 assert.equal(n('asc_account_passkey_recovery_codes'),10);
 assert.equal(sql.prepare("SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes WHERE account_id='a' AND code_digest=?").get('c'.repeat(64)).n,0);
 sql.exec(`
  INSERT INTO asc_account_leaderboard_visibility VALUES('a',1,1,1,0);
  INSERT INTO asc_account_profile_review(account_id,request_id,nickname,bio,decision,submitted_at)
   VALUES('a','r-a','Fixture','','approved',1),('expired','r-expired','Fixture','','approved',1);
  INSERT INTO asc_account_profile_shares VALUES('r-a','profile-a',1);
  INSERT INTO asc_account_profile_reports(request_id,reporter_id,reason,created_at) VALUES('r-expired','a','other',1);
  INSERT INTO asc_account_profile_bio_draft VALUES('a','Fixture bio',1);
  INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since,usage_seconds) VALUES('a',1,0,3000);
  INSERT INTO asc_account_achievements VALUES('a','feedback_first_sent',1);
  INSERT INTO asc_account_cases(id,account_id,kind,reason,created_at) VALUES('case-a','a','feedback','Fixture',1);
  INSERT INTO asc_account_feedback_details VALUES('case-a','Fixture feedback');
  INSERT INTO asc_account_verified_links VALUES('roblox_oidc','test-subject','a',1);
  INSERT INTO asc_account_pairings(code,digest,expires_at,account_id,authorizing_session_id,claimed_session_id,label)
   VALUES('pair-a','pair-digest',200,'a','web-a','loader-a','Fixture');
 `);
 const deletions=await Promise.all([action(a,'delete_account',now,1),action(a,'delete_account',now,1)]);
 assert.deepEqual(deletions.filter(Boolean),[{deleteAfter:end,signedOut:true}]);
 assert.equal(n('asc_account_profile_shares'),0);
 assert.equal(n('asc_account_pairings'),0);
 assert.equal(n('asc_account_passkey_recovery_codes'),2);
 assert.equal(sql.prepare("SELECT COUNT(*) AS n FROM asc_account_sessions WHERE account_id='a' AND revoked_at IS NULL").get().n,0);
 assert.equal(sql.prepare("SELECT COUNT(*) AS n FROM asc_account_sessions WHERE account_id='a' AND digest IN ('digest-a','loader-digest-a')").get().n,0);
 assert.equal(sql.prepare("INSERT INTO asc_account_sessions VALUES('revive','a','new','web',9999999,101,NULL,NULL)").run().changes,0);
 assert.equal(await cancelDeletion(db,{account_id:a.id,epoch:getEpoch(a.id)},'credential-other',now+1),false);
 const cancelFlow={account_id:a.id,epoch:getEpoch(a.id)};
 assert.equal(await cancelDeletion(db,cancelFlow,'credential-a',now+1),true);
 assert.equal(await cancelDeletion(db,cancelFlow,'credential-a',now+2),false);
 assert.equal(n('asc_account_profile_shares'),0);
 assert.equal(sql.prepare("SELECT usage_seconds FROM asc_account_achievement_activity WHERE account_id='a'").get().usage_seconds,3000);
 assert.equal(n('asc_account_achievements'),1);
 sql.prepare("INSERT INTO asc_account_sessions VALUES('web-a-new','a','new','web',9999999,101,NULL,NULL)").run();
 assert.ok(await action({...a,session_id:'web-a-new'},'delete_account',now+10,getEpoch(a.id)));
 assert.ok(await action(expired,'delete_account'));
 await purgeExpiredAccounts(db,secret,end);
 assert.equal(n('asc_accounts'),2);
 assert.equal(await cancelDeletion(db,{account_id:a.id,epoch:getEpoch(a.id)},'credential-a',end+10),false);
 await purgeExpiredAccounts(db,secret,end+10);
 assert.equal(n('asc_accounts'),1);
 for(const table of ['asc_account_passkey_labels','asc_account_profile_bio_draft','asc_account_profile_reports',
  'asc_account_feedback_details','asc_account_verified_links','asc_account_achievements','asc_account_achievement_activity','asc_account_deletions']){
  assert.equal(n(table),0,table);
 }
 assert.equal(n('asc_account_passkeys'),1);
 assert.equal(n('asc_account_passkey_recovery_codes'),1);
 assert.equal(sql.prepare('SELECT id FROM asc_accounts').get().id,other.id);
 const retained=sql.prepare('SELECT * FROM asc_account_moderation_retention').get();
 assert.equal(retained.subject_digest,await moderationDigest(secret,'a'));
 assert.equal(retained.status,'restricted_mode');
 assert.deepEqual(sql.prepare('PRAGMA foreign_key_check').all(),[]);
 await purgeExpiredAccounts(db,secret,retained.expires_at);
 assert.equal(n('asc_account_moderation_retention'),0);
 sql.close();
});
