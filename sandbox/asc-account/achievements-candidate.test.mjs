import test from 'node:test';
import assert from 'node:assert/strict';
import { achievements, evaluateAchievements } from './achievements-candidate.mjs';
const zero={streakDays:0,usageSeconds:0,feedbackSent:0,feedbackApproved:0};
test('catalog has 15 distinct IDs and all original threshold boundaries',()=>{
 assert.equal(achievements.length,15);
 assert.equal(new Set(achievements.map(a=>a.id)).size,15);
 assert.deepEqual(evaluateAchievements(zero),[]);
 for(const a of achievements.filter(a=>a.metric)){
  const snapshot=n=>({...zero,[a.metric]:n,...(a.metric==='feedbackApproved'?{feedbackSent:n}:{})});
  assert.ok(!evaluateAchievements(snapshot(a.threshold-1)).includes(a.id));
  assert.ok(evaluateAchievements(snapshot(a.threshold)).includes(a.id));
 }
});
test('all earned badges persist even after a streak reset; unknown IDs never grant an award',()=>{
 const all=evaluateAchievements({streakDays:20,usageSeconds:2592000,feedbackSent:5,feedbackApproved:5});
 assert.equal(all.length,14);
 assert.deepEqual(evaluateAchievements(zero,[...all,'unknown']),all);
});
test('reject missing, negative, fractional and inconsistent counters',()=>{
 for(const value of [null,-1,1.5,NaN,Infinity,'5',Number.MAX_SAFE_INTEGER+1]){
  assert.throws(()=>evaluateAchievements({...zero,usageSeconds:value}),TypeError);
 }
 assert.throws(()=>evaluateAchievements({}),TypeError);
 assert.throws(()=>evaluateAchievements({...zero,feedbackApproved:5}),TypeError);
});

import {DatabaseSync} from 'node:sqlite';
import {readFileSync} from 'node:fs';
import {awardVerifiedFeedback,readAccountAchievements,refreshOwnAchievements} from './achievements-storage-candidate.mjs';
import {ownAchievementActivity,recordVerifiedHeartbeat} from './achievement-activity.mjs';
import {executeAction,submitAccountFeedback,reviewCaseSnapshot,moderatorCaseQueue,mayExecuteAction} from './account-actions.mjs';

test('server observations count bounded, distinct intervals and preserve awards through a missed UTC day',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_achievements','asc_achievement_activity']){
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={prepare(sql){return {bind(...args){return {execute(){
  const p=sqlite.prepare(sql);
  // node:sqlite accepts numbered parameters as named bindings.
  const indices=[...sql.matchAll(/\?(\d+)/g)].map(x=>x[1]);
  const values=indices.length?[Object.fromEntries(indices.map(x=>[x,args[Number(x)-1]]))]:args;
  return p.columns().length?{results:p.all(...values)}:{meta:p.run(...values)};
 }};}};},async batch(ops){
  sqlite.exec('BEGIN');
  try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}
  catch(e){sqlite.exec('ROLLBACK');throw e;}
 }};
 const day=86400, start=day*10, end=start+day*10;
 sqlite.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES('a','a','synthetic','A',?)").run(start);
 for(const [id,scope,expiry] of [['web','web',end],['one','loader',end],['two','loader',end],['short','loader',start+10]]){
  sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,'a',?,?,?,?)").run(id,id,scope,start,expiry);
 }
 const account={id:'a',session_id:'web',scope:'web'};
 await recordVerifiedHeartbeat(db,'one',1,start);
 assert.deepEqual(await ownAchievementActivity(db,account,start),{trackActivity:false,currentStreak:0,observedSeconds:0});
 await ownAchievementActivity(db,account,start,true);
 await recordVerifiedHeartbeat(db,'one',1,start+1);
 await recordVerifiedHeartbeat(db,'two',1,start+5);
 await recordVerifiedHeartbeat(db,'one',2,start+26);
 await Promise.all([recordVerifiedHeartbeat(db,'two',2,start+30),recordVerifiedHeartbeat(db,'two',2,start+30)]);
 await recordVerifiedHeartbeat(db,'one',1,start+32);
 await recordVerifiedHeartbeat(db,'short',1,start+31);
 await recordVerifiedHeartbeat(db,'web',1,start+31);
 await recordVerifiedHeartbeat(db,'one',3,start+100);
 assert.deepEqual(await ownAchievementActivity(db,account,start+100),{trackActivity:true,currentStreak:1,observedSeconds:29});
 await ownAchievementActivity(db,account,start+101,false);
 await recordVerifiedHeartbeat(db,'one',4,start+125);
 await ownAchievementActivity(db,account,start+130,true);
 await recordVerifiedHeartbeat(db,'one',4,start+131);
 await recordVerifiedHeartbeat(db,'one',3,start+132);
 sqlite.prepare("UPDATE asc_account_sessions SET revoked_at=? WHERE id='one'").run(start+133);
 await recordVerifiedHeartbeat(db,'one',5,start+150);
 assert.equal((await ownAchievementActivity(db,account,start+150)).observedSeconds,29);
 for(let i=1;i<=4;i++)await recordVerifiedHeartbeat(db,'two',i+2,start+day*i);
 assert.equal((await ownAchievementActivity(db,account,start+day*4)).currentStreak,5);
 assert.equal((await ownAchievementActivity(db,account,start+day*6)).currentStreak,0);
 await recordVerifiedHeartbeat(db,'two',7,start+day*6);
 assert.equal((await ownAchievementActivity(db,account,start+day*6)).currentStreak,1);
 const badges=sqlite.prepare("SELECT achievement_id FROM asc_account_achievements WHERE account_id='a' ORDER BY earned_at").all();
 assert.deepEqual(badges.map(badge=>badge.achievement_id),['streak_beginner','streak_user']);
 assert.equal(await ownAchievementActivity(db,account,end),null);
 // The fixture places the server-owned cumulative counter just below its first award.
 sqlite.prepare("UPDATE asc_account_achievement_activity SET usage_seconds=3590 WHERE account_id='a'").run();
 await recordVerifiedHeartbeat(db,'two',8,start+day*6+10);
 await recordVerifiedHeartbeat(db,'two',8,start+day*6+10);
 assert.equal((await ownAchievementActivity(db,account,start+day*6+10)).observedSeconds,3600);
 assert.equal(sqlite.prepare("SELECT COUNT(*) AS n FROM asc_account_achievements WHERE account_id='a' AND achievement_id='usage_first_hour'").get().n,1);
 sqlite.close();
});

test('verified native feedback events award on submission and fifth approval without requiring a read',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 for(const name of ['asc_unified_account','asc_passkey_account_actions','asc_achievements']){
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={prepare(sql){return {bind(...args){return {first:async()=>sqlite.prepare(sql).get(...args)||null,all:async()=>({results:sqlite.prepare(sql).all(...args)}),execute(){
  const p=sqlite.prepare(sql);
  return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)};
 }};}};},async batch(ops){
  sqlite.exec('BEGIN');
  try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}
  catch(e){sqlite.exec('ROLLBACK');throw e;}
 }};
 for(const id of ['author','moderator']){
  sqlite.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?, ?,1)").run(id,id,'synthetic',id);
  sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run(id,id,id);
 }
 const actor={id:'moderator',session_id:'moderator',status:'normal'};
 const author={id:'author',session_id:'author'};
 const env={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',
  ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ACCOUNT_FEEDBACK_MODERATOR_IDS:actor.id};
 const awards=()=>sqlite.prepare('SELECT achievement_id,account_id,earned_at FROM asc_account_achievements ORDER BY earned_at').all().map(r=>Object.values(r));
 assert.equal(mayExecuteAction(actor,'set_status',env),false);
 assert.equal(await executeAction(db,actor,{action:'set_status',target:author.id,status:'banned',reason:'Synthetic',message:''},2,env),false);
 const own=await submitAccountFeedback(db,actor,{topic:'Own QA feedback',description:'Synthetic'},1,false);
 const appeal='other-appeal';
 sqlite.prepare("INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at) VALUES(?,?,'violation','reviewing','Synthetic',1)").run(appeal,author.id);
 assert.equal(await reviewCaseSnapshot(db,actor,own,2,env),null);
 assert.equal(await reviewCaseSnapshot(db,actor,appeal,2,env),null);
 assert.equal((await moderatorCaseQueue(db,actor,2,env,true)).total,0);
 assert.equal(await moderatorCaseQueue(db,author,2,env),null);
 for(let i=0;i<5;i++){
  const id=await submitAccountFeedback(db,author,{topic:'QA feedback',description:'Synthetic'},2+i,true);
  assert.ok(id);
  assert.deepEqual(awards(),[['feedback_first_sent','author',2]]);
  const queue=await moderatorCaseQueue(db,actor,10+i,env);
  assert.equal(queue.total,1);
  assert.deepEqual(queue.cases.map(c=>c.id),[id]);
  assert.equal('arcId' in queue.cases[0],false);
  assert.equal((await moderatorCaseQueue(db,actor,10+i,env,true)).total,1);
  const review={action:'review_case',caseId:id,decision:'approved',message:'',snapshot:await reviewCaseSnapshot(db,actor,id,10+i,env)};
  assert.ok(review.snapshot);
  if(i===0){
   sqlite.prepare("UPDATE asc_account_feedback_details SET topic='Changed topic' WHERE case_id=?").run(id);
   assert.equal(await executeAction(db,actor,review,10+i,env),false);
   review.snapshot=await reviewCaseSnapshot(db,actor,id,10+i,env);
   assert.equal(await executeAction(db,actor,review,10+i,{...env,ACCOUNT_FEEDBACK_MODERATOR_IDS:''}),false);
  }
  assert.equal(await executeAction(db,actor,review,10+i,env),true);
  assert.equal(await executeAction(db,actor,review,10+i,env),false);
  assert.equal((await moderatorCaseQueue(db,actor,10+i,env,true)).total,0);
 }
 assert.deepEqual(awards(),[['feedback_first_sent','author',2],['feedback_approved_five','author',14]]);
 assert.equal(sqlite.prepare('SELECT status FROM asc_account_cases WHERE id=?').get(own).status,'reviewing');
 assert.equal(sqlite.prepare('SELECT status FROM asc_account_cases WHERE id=?').get(appeal).status,'reviewing');
 sqlite.close();
});
test('isolated achievement storage is additive, account-scoped, idempotent and counts verified native feedback only',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account_ISOLATED_QA_ONLY.sql','asc_passkey_account_actions_ISOLATED_QA_ONLY.sql','asc_achievements_ISOLATED_QA_ONLY.sql','asc_achievements_ISOLATED_QA_ONLY.sql']){
  sqlite.exec(readFileSync(new URL('../../migrations/'+name,import.meta.url),'utf8'));
 }
 const db={prepare(sql){return {bind(...args){return {
  all:async()=>({results:sqlite.prepare(sql).all(...args)}),
  run:()=>{const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)};}
 };}};},async batch(ops){
  sqlite.exec('BEGIN');
  try{const out=ops.map(x=>x.run());sqlite.exec('COMMIT');return out;}catch(e){sqlite.exec('ROLLBACK');throw e;}
 }};
 for(const id of ['a','b'])sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,id,'synthetic',id,1);
 function add(id,owner,status='approved',kind='feedback',details=true,legacy=null){
  sqlite.prepare('INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at,legacy_source,legacy_id) VALUES(?,?,?,?,?,?,?,?)').run(id,owner,kind,status,'synthetic',1,legacy,legacy?id:null);
  if(details)sqlite.prepare('INSERT INTO asc_account_feedback_details(case_id,topic) VALUES(?,?)').run(id,'QA topic');
 }
 add('other','b');
 add('legacy','a','approved','feedback',true,'feedback');
 add('no-details','a','approved','feedback',false);
 add('ban','a','approved','ban');
 await awardVerifiedFeedback(db,'a',10);
 assert.deepEqual(await readAccountAchievements(db,'a'),[]);
 for(let i=0;i<4;i++)add('case-'+i,'a');
 add('pending','a','reviewing');
 await awardVerifiedFeedback(db,'a',20);
 assert.deepEqual((await readAccountAchievements(db,'a')).map(x=>x.id),['feedback_first_sent']);
 sqlite.prepare("UPDATE asc_account_cases SET status='approved' WHERE id='pending'").run();
 await awardVerifiedFeedback(db,'a',30);
 await awardVerifiedFeedback(db,'a',40);
 const earned=await readAccountAchievements(db,'a');
 assert.deepEqual(earned.map(x=>[x.id,x.earnedAt]),[['feedback_first_sent',20],['feedback_approved_five',30]]);
 assert.deepEqual(await readAccountAchievements(db,'b'),[]);
 sqlite.prepare("UPDATE asc_account_cases SET status='closed' WHERE account_id='a'").run();
 await awardVerifiedFeedback(db,'a',50);
 assert.deepEqual(await readAccountAchievements(db,'a'),earned);
 assert.throws(()=>sqlite.prepare('INSERT INTO asc_account_achievements VALUES(?,?,?)').run('a','unknown',1));
 assert.throws(()=>sqlite.prepare('INSERT INTO asc_account_achievements VALUES(?,?,?)').run('missing','streak_user',1));
 // Owner route rechecks the verified web session atomically with awards.
 sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)").run('s','b','digest-b',1,100);
 const own={id:'b',session_id:'s',scope:'web'};
 assert.deepEqual((await refreshOwnAchievements(db,own,60)).map(x=>x.id),['feedback_first_sent']);
 assert.equal(await refreshOwnAchievements(db,{...own,id:'a'},60),null);
 assert.equal(await refreshOwnAchievements(db,own,100),null);
 await assert.rejects(refreshOwnAchievements(db,{...own,scope:'loader'},60),TypeError);
 sqlite.prepare("UPDATE asc_account_sessions SET revoked_at=61 WHERE id='s'").run();
 assert.equal(await refreshOwnAchievements(db,own,62),null);
 sqlite.close();
});

import {ownLeaderboardDraft,parseVisibility,projectCompactCard} from './leaderboard-visibility-candidate.mjs';
test('compact projection excludes identity and moderation data and shares only chosen fields',()=>{
 const row={listed:1,appearance:1,badges:1,status:'normal',nickname:'QA Card',username:'private',id:'private-id',profile_image:'123',banner_image:'456',banner_color:'#ABCDEF',password_hash:'private-hash',reason:'private-reason'};
 const earned=[{achievement_id:'feedback_first_sent',earned_at:1},{achievement_id:'unknown'}];
 const card=projectCompactCard(row,earned);
 assert.deepEqual(Object.keys(card),['nickname','image','banner','bannerColor','achievements']);
 assert.equal(card.image,'123');assert.equal(card.banner,'456');assert.equal(card.achievements.length,1);
 assert.doesNotMatch(JSON.stringify(card),/private|earned_at|unknown/);
 assert.equal(projectCompactCard({...row,listed:0},earned),null);
 assert.equal(projectCompactCard({...row,status:'banned'},earned),null);
 assert.deepEqual(projectCompactCard({...row,appearance:0,badges:0},earned),{nickname:'QA Card',image:null,banner:null,bannerColor:'#003264',achievements:[]});
 assert.equal(projectCompactCard({...row,banner_image:'https://example.invalid',banner_color:'bad'},earned).banner,null);
 assert.deepEqual(parseVisibility({listed:true,badges:false}),{listed:true,appearance:true,badges:false});
 assert.equal(parseVisibility({accountId:'other'}),undefined);
 assert.equal(parseVisibility({listed:true,appearance:false,badges:true,rank:1}),undefined);
 assert.deepEqual(parseVisibility({listed:false,appearance:true,badges:true}),{listed:false,appearance:false,badges:false});
});
test('visibility draft is private by default and rechecks owner, expiry and revocation',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_achievements','asc_leaderboard_visibility']){
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={prepare(sql){return {bind(...args){return {execute(){const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)}}};}};},async batch(ops){sqlite.exec('BEGIN');try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}catch(e){sqlite.exec('ROLLBACK');throw e;}}};
 for(const id of ['a','b'])sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,id,'synthetic','QA '+id,1);
 sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run('session-a','a','digest-a');
 sqlite.prepare('INSERT INTO asc_account_achievements VALUES(?,?,?)').run('a','feedback_first_sent',1);
 const owner={id:'a',session_id:'session-a',scope:'web'};
 const opt={listed:true,appearance:true,badges:true};
 assert.deepEqual(await ownLeaderboardDraft(db,owner,2),{visibility:{listed:false,appearance:false,badges:false},preview:null});
 assert.equal(await ownLeaderboardDraft(db,{...owner,id:'b'},2,opt),null);
 sqlite.prepare("UPDATE asc_accounts SET profile_image='123',banner_image='456',profile_thumbnail='https://t0.rbxcdn.com/avatar',banner_thumbnail='https://example.invalid/banner' WHERE id='a'").run();
 const saved=await ownLeaderboardDraft(db,owner,3,opt);assert.equal(saved.preview.nickname,'QA a');assert.equal(saved.preview.achievements.length,1);
 assert.equal(saved.preview.imageThumbnail,'https://t0.rbxcdn.com/avatar');assert.equal(saved.preview.bannerThumbnail,null);
 const noAppearance=await ownLeaderboardDraft(db,owner,3,{...opt,appearance:false});
 assert.equal(noAppearance.preview.imageThumbnail,null);assert.equal(noAppearance.preview.bannerThumbnail,null);
 assert.equal(await ownLeaderboardDraft(db,owner,100,opt),null);
 sqlite.prepare("UPDATE asc_accounts SET status='restricted_mode' WHERE id='a'").run();
 assert.equal((await ownLeaderboardDraft(db,owner,4)).preview,null);
 assert.deepEqual(await ownLeaderboardDraft(db,owner,5,opt),{denied:true});
 assert.equal((await ownLeaderboardDraft(db,owner,6,{...opt,listed:false})).preview,null);
 sqlite.prepare("UPDATE asc_account_sessions SET revoked_at=7 WHERE id='session-a'").run();
 assert.equal(await ownLeaderboardDraft(db,owner,8,opt),null);
 assert.equal(sqlite.prepare('SELECT count(*) AS n FROM asc_account_leaderboard_visibility WHERE account_id=?').get('b').n,0);
 sqlite.close();
});

import {parseBioDraft,ownBioDraft} from './profile-bio-draft-candidate.mjs';
test('Bio draft validates size, text and basic contact screening',()=>{
 assert.equal(parseBioDraft({bio:'  Hello\r\nWorld  '}),'Hello\nWorld');
 assert.equal(parseBioDraft({bio:''}),'');
 assert.equal(parseBioDraft({bio:'😀'.repeat(200)}),'😀'.repeat(200));
 for(const bio of ['a'.repeat(201),'https://example.com','name@example.com','123456789','abc\u0000'])assert.equal(parseBioDraft({bio}),undefined);
 assert.equal(parseBioDraft({bio:'hello',accountId:'another'}),undefined);
});
test('Bio is owner-only and inaccessible to expired or revoked sessions',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_profile_bio_draft'])sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const db={prepare(sql){return {bind(...args){return {execute(){const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)}}};}};},async batch(ops){sqlite.exec('BEGIN');try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}catch(e){sqlite.exec('ROLLBACK');throw e;}}};
 for(const id of ['a','b'])sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,id,'synthetic','QA '+id,1);
 sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run('session-a','a','digest-a');
 const owner={id:'a',session_id:'session-a',scope:'web'};
 assert.deepEqual(await ownBioDraft(db,owner,2),{bio:''});
 assert.deepEqual(await ownBioDraft(db,owner,3,'Hello'),{bio:'Hello'});
 assert.equal(await ownBioDraft(db,{...owner,id:'b'},4),null);
 assert.equal(await ownBioDraft(db,owner,100),null);
 assert.equal(projectCompactCard({listed:1,appearance:1,badges:0,status:'normal',nickname:'QA',bio:'Hello'}).bio,undefined);
 sqlite.prepare("UPDATE asc_accounts SET status='restricted_mode' WHERE id='a'").run();
 assert.deepEqual(await ownBioDraft(db,owner,5,'new'),{denied:true});
 assert.deepEqual(await ownBioDraft(db,owner,6,''),{bio:''});
 sqlite.prepare("UPDATE asc_account_sessions SET revoked_at=7 WHERE id='session-a'").run();
 assert.equal(await ownBioDraft(db,owner,8),null);
 sqlite.close();
});

import {projectReviewedProfile} from './account-leaderboard-read-model.mjs';
test('reviewed profile contract requires new consent and exact reviewed content',()=>{
 const snapshot={nickname:'QA profile',profile_image:'123',banner_image:'456',banner_color:'#003264',bio:'I enjoy art.'};
 const row={...snapshot,snapshot,status:'normal',listed:1,badges:1,shareConsent:true,profileRevision:1,id:'private-id',username:'private-name'};
 const review={decision:'approved',profileRevision:1,snapshot:{...snapshot}};
 const earned=[{achievement_id:'feedback_first_sent'}];
 const card=projectReviewedProfile(row,review,earned);
 assert.equal(card.bio,'I enjoy art.');
 assert.equal(card.image,'123');
 assert.equal(card.achievements.length,1);
 assert.doesNotMatch(JSON.stringify(card),/private-id|private-name|shareConsent|profileRevision/);
 for(const change of [{listed:0},{shareConsent:false},{shareConsent:undefined},{status:'restricted_mode'},{profileRevision:2},{bio:'Changed'}]){
  assert.equal(projectReviewedProfile({...row,...change},review,earned),null);
 }
 assert.equal(projectReviewedProfile(row,{...review,decision:'pending'},earned),null);
 assert.equal(projectReviewedProfile(row,{...review,snapshot:{...snapshot,bio:'Other'}},earned),null);
 const hidden=projectReviewedProfile({...row,badges:0},review,earned);
 assert.equal(hidden.achievements.length,0);
 assert.equal(hidden.image,'123');
 assert.equal(hidden.bio,'I enjoy art.');
});

import {ownProfileReview,parseProfileReview,profileReviewEnabled} from './profile-review-candidate.mjs';
test('profile review requires explicit fresh consent and remains disabled by default',()=>{
 assert.equal(parseProfileReview({}),'read');
 assert.equal(parseProfileReview({action:'submit',consent:true}),'submit');
 for(const x of [{action:'submit'},{action:'submit',consent:false},{action:'approve'},{action:'submit',consent:true,id:'other'}])assert.equal(parseProfileReview(x),undefined);
 assert.equal(profileReviewEnabled({}),false);
});
test('profile review is owner-only, idempotent and canceled by changed content or withdrawal',async()=>{
 const sqlite=new DatabaseSync(':memory:');
 sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_leaderboard_visibility','asc_profile_bio_draft','asc_profile_review']){
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 }
 const db={prepare(sql){return {bind(...args){return {execute(){const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)}}};}};},async batch(ops){sqlite.exec('BEGIN');try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}catch(e){sqlite.exec('ROLLBACK');throw e;}}};
 for(const id of ['a','b'])sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,id,'synthetic','QA '+id,1);
 sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run('session-a','a','digest-a');
 const owner={id:'a',session_id:'session-a',scope:'web'};
 assert.deepEqual(await ownProfileReview(db,owner,2),{eligible:false,state:'not_submitted'});
 assert.deepEqual(await ownProfileReview(db,owner,2,'submit'),{denied:true});
 sqlite.prepare("INSERT INTO asc_account_leaderboard_visibility VALUES('a',1,1,0,2)").run();
 assert.deepEqual(await ownProfileReview(db,owner,3),{eligible:true,state:'not_submitted'});
 assert.equal(await ownProfileReview(db,{...owner,id:'b'},3,'submit'),null);
 assert.deepEqual(await ownProfileReview(db,owner,4,'submit'),{eligible:true,state:'pending'});
 const initial=sqlite.prepare("SELECT request_id FROM asc_account_profile_review WHERE account_id='a'").get().request_id;
 await ownProfileReview(db,owner,5,'submit');
 assert.equal(sqlite.prepare("SELECT request_id FROM asc_account_profile_review WHERE account_id='a'").get().request_id,initial);
 sqlite.prepare("UPDATE asc_account_leaderboard_visibility SET badges=1 WHERE account_id='a'").run();
 assert.equal((await ownProfileReview(db,owner,6)).state,'pending');
 sqlite.prepare("INSERT INTO asc_account_profile_bio_draft VALUES('a','Hello',6)").run();
 assert.equal((await ownProfileReview(db,owner,7)).state,'not_submitted');
 await ownProfileReview(db,owner,8,'submit');
 assert.notEqual(sqlite.prepare("SELECT request_id FROM asc_account_profile_review WHERE account_id='a'").get().request_id,initial);
 sqlite.prepare("UPDATE asc_accounts SET nickname='Changed' WHERE id='a'").run();
 assert.equal((await ownProfileReview(db,owner,9)).state,'not_submitted');
 await ownProfileReview(db,owner,10,'submit');
 sqlite.prepare("UPDATE asc_account_leaderboard_visibility SET listed=0,appearance=0,badges=0 WHERE account_id='a'").run();
 assert.deepEqual(await ownProfileReview(db,owner,11),{eligible:false,state:'not_submitted'});
 sqlite.prepare("UPDATE asc_account_leaderboard_visibility SET listed=1,appearance=1 WHERE account_id='a'").run();
 await ownProfileReview(db,owner,12,'submit');
 assert.equal((await ownProfileReview(db,owner,13,'withdraw')).state,'not_submitted');
 assert.equal(await ownProfileReview(db,owner,100,'submit'),null);
 sqlite.prepare("UPDATE asc_account_sessions SET revoked_at=14 WHERE id='session-a'").run();
 assert.equal(await ownProfileReview(db,owner,15,'submit'),null);
 assert.equal(sqlite.prepare('SELECT count(*) AS n FROM asc_account_profile_review').get().n,0);
 sqlite.close();
});

import {applyProfileReviewDecision,moderatorProfileQueue,parseReviewDecision} from './profile-review-candidate.mjs';
test('private moderator queue and decisions require allowlist, active web session, exact pending request and no self-review',async()=>{
 const sqlite=new DatabaseSync(':memory:');sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_leaderboard_visibility','asc_profile_bio_draft','asc_profile_review','asc_profile_review_actions'])
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const db={prepare(sql){return {bind(...args){return {first:async()=>sqlite.prepare(sql).get(...args)||null,execute(){const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)}}};}};},async batch(ops){sqlite.exec('BEGIN');try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}catch(e){sqlite.exec('ROLLBACK');throw e;}}};
 for(const id of ['mod','member']){
  sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,id,'synthetic','QA '+id,1);
  sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run('session-'+id,id,'digest-'+id);
  sqlite.prepare("INSERT INTO asc_account_leaderboard_visibility VALUES(?,1,1,0,2)").run(id);
  await ownProfileReview(db,{id,session_id:'session-'+id,scope:'web'},3,'submit');
 }
 const env={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ASC_ACCOUNT_LEADERBOARD_PREVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_BIO:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_REVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_MODERATION:'isolated-qa-enabled',ACCOUNT_PROFILE_MODERATOR_IDS:'mod'};
 const mod={id:'mod',session_id:'session-mod',scope:'web',status:'normal'};
 const member={id:'member',session_id:'session-member',scope:'web',status:'normal'};
 sqlite.prepare("UPDATE asc_accounts SET profile_image='123',banner_image='456',profile_thumbnail='https://t0.rbxcdn.com/avatar',banner_thumbnail='https://example.invalid/banner' WHERE id='member'").run();
 await ownProfileReview(db,member,4,'submit');
 const {profiles:queue,total}=await moderatorProfileQueue(db,mod,4,env);
 assert.equal(total,1);
 assert.deepEqual(await moderatorProfileQueue(db,mod,4,env,true),{total:1});
 assert.equal(await moderatorProfileQueue(db,member,4,env,true),null);
 assert.equal(queue[0].imageThumbnail,'https://t0.rbxcdn.com/avatar');
 assert.equal(queue[0].bannerThumbnail,null);
 assert.equal(queue.length,1);assert.equal(queue[0].nickname,'QA member');assert.equal(queue[0].account_id,undefined);
 assert.equal(await moderatorProfileQueue(db,member,4,env),null);
 assert.equal(await moderatorProfileQueue(db,mod,100,env),null);
 const action={action:'review_profile',requestId:queue[0].requestId,decision:'approved'};
 assert.equal(parseReviewDecision({...action,id:'member'}),null);
 assert.equal(await applyProfileReviewDecision(db,member,action,4,env),false);
 const self=sqlite.prepare("SELECT request_id FROM asc_account_profile_review WHERE account_id='mod'").get().request_id;
 assert.equal(await applyProfileReviewDecision(db,mod,{...action,requestId:self},4,env),false);
 sqlite.prepare("UPDATE asc_accounts SET nickname='Changed' WHERE id='member'").run();
 assert.equal(await applyProfileReviewDecision(db,mod,action,5,env),false);
 await ownProfileReview(db,member,6,'submit');
 const fresh={...action,requestId:(await moderatorProfileQueue(db,mod,6,env)).profiles[0].requestId,decision:'denied'};
 assert.equal(await applyProfileReviewDecision(db,mod,fresh,7,env),true);
 assert.equal(await applyProfileReviewDecision(db,mod,fresh,8,env),false);
 assert.equal((await ownProfileReview(db,member,8)).state,'denied');
 assert.deepEqual(await moderatorProfileQueue(db,mod,8,env),{total:0,profiles:[]});
 await ownProfileReview(db,member,9,'withdraw');
 await ownProfileReview(db,member,10,'submit');
 const resubmitted=await moderatorProfileQueue(db,mod,10,env);
 assert.equal(resubmitted.total,1);
 assert.notEqual(resubmitted.profiles[0].requestId,fresh.requestId);
 assert.equal(await applyProfileReviewDecision(db,mod,{...fresh,decision:'approved'},10,env),false);
 assert.equal((await ownProfileReview(db,member,10)).state,'pending');
 sqlite.close();
});

import {ownProfileSharing,readSharedProfiles,reportSharedProfile} from './shared-account-profiles.mjs';
test('approved profile consent, badge choice, reporting, withdrawal and activity are independent',async()=>{
 const sqlite=new DatabaseSync(':memory:');sqlite.exec('PRAGMA foreign_keys=ON');
 for(const name of ['asc_unified_account','asc_achievements','asc_achievement_activity','asc_leaderboard_visibility','asc_profile_bio_draft','asc_profile_review','asc_shared_profiles'])
  sqlite.exec(readFileSync(new URL('../../migrations/'+name+'_ISOLATED_QA_ONLY.sql',import.meta.url),'utf8'));
 const db={prepare(sql){return {bind(...args){return {
  first:async()=>sqlite.prepare(sql).get(...args)||null,
  execute(){const p=sqlite.prepare(sql);return p.columns().length?{results:p.all(...args)}:{meta:p.run(...args)};},
 };}};},async batch(ops){
  sqlite.exec('BEGIN');
  try{const r=ops.map(x=>x.execute());sqlite.exec('COMMIT');return r;}
  catch(e){sqlite.exec('ROLLBACK');throw e;}
 }};
 const users={};
 for(const id of ['owner','reader','second','mod']){
  users[id]={id,session_id:'session-'+id,scope:'web',status:'normal'};
  sqlite.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)').run(id,'secret_'+id,'hidden-hash','QA '+id,1);
  sqlite.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',1,100)").run(users[id].session_id,id,'digest-'+id);
 }
 const {owner,reader,second,mod}=users;
 sqlite.prepare("INSERT INTO asc_account_leaderboard_visibility VALUES('owner',1,1,1,2)").run();
 sqlite.prepare("INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since,last_day,streak_days,usage_seconds) VALUES('owner',1,2,1,4,3000)").run();
 const metrics=()=>sqlite.prepare("SELECT opted_in,streak_days,usage_seconds FROM asc_account_achievement_activity WHERE account_id='owner'").get();
 const original=metrics();
 for(const badge of ['feedback_first_sent','streak_beginner'])sqlite.prepare("INSERT INTO asc_account_achievements VALUES('owner',?,2)").run(badge);
 await ownProfileReview(db,owner,3,'submit');
 const env={ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ASC_ACCOUNT_LEADERBOARD_PREVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_BIO:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_REVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_MODERATION:'isolated-qa-enabled',ASC_ACCOUNT_SHARED_PROFILES:'isolated-qa-enabled',ACCOUNT_PROFILE_MODERATOR_IDS:'mod'};
 const {profiles:[review]}=await moderatorProfileQueue(db,mod,4,env);
 assert.deepEqual(await ownProfileSharing(db,owner,4,'share'),{denied:true});
 const approve={action:'review_profile',requestId:review.requestId,decision:'approved'};
 assert.equal(await applyProfileReviewDecision(db,mod,approve,5,env),true);
 assert.deepEqual(await readSharedProfiles(db,reader,5),[]);
 assert.deepEqual(await ownProfileSharing(db,owner,6,'share'),{eligible:true,shared:true});
 const [card]=await readSharedProfiles(db,reader,6);
 assert.deepEqual(card.achievements.map(x=>x.id),['feedback_first_sent']);
 assert.doesNotMatch(JSON.stringify(card),/secret_|hidden-hash|digest|streak/);
 assert.equal(await reportSharedProfile(db,owner,7,card.profileKey,'other'),false);
 assert.equal(await reportSharedProfile(db,reader,7,card.profileKey,'personal_information'),true);
 const {profiles:[first],total:firstTotal}=await moderatorProfileQueue(db,mod,7,env);
 assert.equal(firstTotal,1);
 assert.deepEqual(first.reportReasons,['personal_information']);
 assert.equal(await reportSharedProfile(db,reader,7,card.profileKey,'other'),false);
 assert.equal(await reportSharedProfile(db,second,8,card.profileKey,'other'),true);
 assert.equal(await applyProfileReviewDecision(db,mod,{...approve,reportFence:first.reportFence},8,env),false);
 const {profiles:[latest],total:latestTotal}=await moderatorProfileQueue(db,mod,8,env);
 assert.equal(latestTotal,1,'multiple reports for one reviewed profile count once');
 assert.equal(await applyProfileReviewDecision(db,mod,{...approve,reportFence:latest.reportFence},9,env),true);
 assert.deepEqual(await moderatorProfileQueue(db,mod,9,env),{total:0,profiles:[]});
 assert.deepEqual(await readSharedProfiles(db,reader,9),[]);
 assert.equal((await readSharedProfiles(db,mod,9)).length,1);
 sqlite.prepare("UPDATE asc_account_leaderboard_visibility SET badges=0 WHERE account_id='owner'").run();
 assert.deepEqual((await readSharedProfiles(db,mod,10))[0].achievements,[]);
 assert.equal((await readSharedProfiles(db,mod,10))[0].nickname,card.nickname);
 assert.deepEqual(await ownProfileSharing(db,owner,11,'unshare'),{eligible:true,shared:false});
 assert.deepEqual(await readSharedProfiles(db,mod,11),[]);
 await ownProfileSharing(db,owner,12,'share');
 await ownLeaderboardDraft(db,owner,13,{listed:false,appearance:false,badges:false});
 assert.deepEqual(await readSharedProfiles(db,mod,13),[]);
 assert.equal(sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_profile_shares').get().n,0);
 assert.deepEqual(metrics(),original);
 assert.equal(sqlite.prepare('SELECT COUNT(*) AS n FROM asc_account_achievements').get().n,2);
 assert.equal(await readSharedProfiles(db,reader,100),null);
 sqlite.close();
});
