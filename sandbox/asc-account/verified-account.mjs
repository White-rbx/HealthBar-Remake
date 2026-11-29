// Protected Account Edge only. A badge never creates an identity link or migration entitlement.
import {createRobloxPublicDirectory,validClaimedId} from '../feedback-admin-roblox-directory.mjs';
import {sha} from './security.mjs';

const day = 86400;
const id = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
const statuses = ['pending','reviewing','additional_information','approved','denied','revoked'];
const activeStatuses = "'pending','reviewing','additional_information','approved'";
const activeWeb = `EXISTS(SELECT 1 FROM asc_accounts a JOIN asc_account_sessions s ON s.account_id=a.id
 WHERE a.id=?1 AND a.epoch=?2 AND s.id=?3 AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>?4
 AND a.status='normal' AND NOT EXISTS(SELECT 1 FROM asc_account_deletions d WHERE d.account_id=a.id)
 AND (?5 IS NULL OR EXISTS(SELECT 1 FROM asc_account_passkeys p WHERE p.credential_id=?5 AND p.account_id=a.id)))`;
const context = (account, now, key = null) => [account.id,account.epoch,account.session_id,now,key];
const edge = 'https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev';
const settings = (env, key, fallback, max) => {
 const raw = env['ASC_VERIFICATION_'+key];
 const value = Number(raw);
 return /^[1-9][0-9]*$/.test(raw || '') && value <= max ? value : fallback;
};

export function verifiedAccountEnabled(env, origin) {
 return origin === edge && env.ASC_ACCOUNT_MODE === 'isolated-qa'
  && env.ASC_ACCOUNT_AUTH_MODE === 'passkey' && env.ASC_ACCOUNT_LAUNCH_STATE === 'isolated-test-enabled'
  && env.ASC_ACCOUNT_SECURITY === 'isolated-qa-enabled'
  && env.ASC_VERIFIED_ACCOUNT === 'protected-isolated-qa-enabled'
  && typeof env.ASC_VERIFIED_FOUNDER_ID === 'string' && id.test(env.ASC_VERIFIED_FOUNDER_ID);
}

export const isVerificationFounder = (account, env) =>
 account?.status === 'normal' && account.id === env.ASC_VERIFIED_FOUNDER_ID;

export function parseVerificationSubmission(body) {
 if (!Object.keys(body).every(k => ['id','robloxUserId','robloxUsername','support','turnstile'].includes(k))
  || typeof body.id !== 'string' || !id.test(body.id)
  || !validClaimedId(body.robloxUserId)
  || typeof body.robloxUsername !== 'string' || !/^[A-Za-z0-9_]{3,20}$/.test(body.robloxUsername)
  || typeof body.support !== 'string' || body.support.length > 1000) return null;
 return {id:body.id,userId:body.robloxUserId,username:body.robloxUsername,support:body.support.trim()};
}

const digest = input => sha(JSON.stringify([input.userId,input.username,input.support]));
const denied = (status, code, retryAfter) => ({status,code,retryAfter});

export async function existingVerification(db, account, input, now) {
 const row = await db.prepare(`SELECT id,status,submission_hash FROM asc_verification_requests
  WHERE account_id=?1 AND id=?6 AND ${activeWeb}`).bind(...context(account,now),input.id).first();
 if (!row) return null;
 return row.submission_hash === await digest(input) ? {id:row.id,state:row.status}
  : denied(409,'verification_key_conflict');
}

export async function submitVerification(db,account,input,now,env) {
 const cooldown = settings(env,'COOLDOWN',600,day);
 const daily = settings(env,'DAILY',3,20);
 const global = settings(env,'GLOBAL_DAILY',150,1000);
 const denial = settings(env,'DENIAL_COOLDOWN',day,7*day);
 const start = now-day;
 const [written, readiness] = await db.batch([
  db.prepare(`INSERT INTO asc_verification_requests(account_id,id,submission_hash,roblox_user_id,roblox_username,
    support,status,created_at,updated_at,actor_id,last_action)
   SELECT ?1,?6,?7,?8,?9,?10,'pending',?4,?4,?1,'submitted' WHERE ${activeWeb}
   AND NOT EXISTS(SELECT 1 FROM asc_verification_requests WHERE account_id=?1 AND
    (status IN (${activeStatuses}) OR created_at>?11 OR restricted_until>?4 OR denied_at>?12))
   AND (SELECT count(*) FROM asc_verification_requests WHERE account_id=?1 AND created_at>?13)<?14
   AND (SELECT count(*) FROM asc_verification_requests WHERE created_at>?13)<?15
   AND (SELECT count(*) FROM asc_verification_requests)<25000
   ON CONFLICT DO NOTHING RETURNING id,status`).bind(...context(account,now),input.id,await digest(input),
     input.userId,input.username,input.support,now-cooldown,now-denial,start,daily,global),
  db.prepare(`SELECT ${activeWeb} AS valid,
    EXISTS(SELECT 1 FROM asc_verification_requests WHERE account_id=?1 AND status IN (${activeStatuses})) AS busy,
    (SELECT count(*) FROM asc_verification_requests)>=25000 AS capacity,
    MAX(COALESCE((SELECT MAX(created_at)+?6 FROM asc_verification_requests WHERE account_id=?1),0),
        COALESCE((SELECT MAX(denied_at)+?7 FROM asc_verification_requests WHERE account_id=?1),0),
        COALESCE((SELECT MAX(restricted_until) FROM asc_verification_requests WHERE account_id=?1),0),
        COALESCE((SELECT created_at+?8 FROM asc_verification_requests WHERE account_id=?1 AND created_at>?9
          ORDER BY created_at DESC LIMIT 1 OFFSET ?10),0),
        COALESCE((SELECT created_at+?8 FROM asc_verification_requests WHERE created_at>?9
          ORDER BY created_at DESC LIMIT 1 OFFSET ?11),0)) AS next`).bind(...context(account,now),cooldown,denial,day,start,daily-1,global-1),
 ]);
 if (written.results?.length) return {id:input.id,state:'pending'};
 const replay = await existingVerification(db,account,input,now);
 if (replay) return replay;
 const guard = readiness.results?.[0];
 if (!guard?.valid) return denied(403,'forbidden');
 if (guard.capacity) return denied(503,'verification_capacity');
 if (guard.busy) return denied(409,'verification_active');
 if (guard.next > now) {
  await db.prepare(`INSERT INTO asc_verification_blocked(utc_day,total) VALUES(?,1)
   ON CONFLICT(utc_day) DO UPDATE SET total=total+1`).bind(Math.floor(now/day)).run();
  return denied(429,'verification_cooldown',guard.next-now);
 }
 return denied(409,'no_status_change');
}

export async function ownVerification(db,account,now) {
 const [rows, events] = await db.batch([
  db.prepare(`SELECT id,status,revision,followups,created_at AS createdAt,public_message AS message
   FROM asc_verification_requests WHERE account_id=?1 AND ${activeWeb}
   ORDER BY CASE status WHEN 'approved' THEN 0 WHEN 'additional_information' THEN 1 ELSE 2 END,created_at DESC,id LIMIT 20`)
   .bind(...context(account,now)),
  db.prepare(`SELECT request_id AS requestId,action,status,message,happened_at AS at
   FROM asc_verification_history WHERE account_id=?1 AND ${activeWeb} ORDER BY happened_at DESC,revision DESC LIMIT 40`)
   .bind(...context(account,now)),
 ]);
 const requests = rows.results || [];
 return {verified:requests.some(r=>r.status==='approved'),requests,events:events.results || []};
}

export async function verificationQueue(db,account,now,env,body) {
 if (!isVerificationFounder(account,env)) return null;
 if (!Object.keys(body).every(k=>['arcId','status','offset'].includes(k))
   || (body.arcId && (typeof body.arcId !== 'string' || !id.test(body.arcId)))
   || (body.status && !statuses.includes(body.status))
   || (body.offset !== undefined && (!Number.isInteger(body.offset) || body.offset<0 || body.offset>100000))) return false;
 const [queue, counts, stats, events] = await db.batch([
  db.prepare(`SELECT r.id,r.account_id AS arcId,r.roblox_user_id AS robloxUserId,r.roblox_username AS robloxUsername,
    r.support,r.status,r.revision,r.public_message AS message,r.restricted_until AS restrictedUntil,r.created_at AS createdAt,
    e.source_ref AS legacySource,e.participated_before_cutoff AS legacyParticipant
   FROM asc_verification_requests r LEFT JOIN asc_verification_legacy_evidence e
   ON e.roblox_user_id=r.roblox_user_id AND e.roblox_username=r.roblox_username COLLATE NOCASE
   WHERE ${activeWeb} AND (?6 IS NULL OR r.account_id=?6) AND (?7 IS NULL OR r.status=?7)
   ORDER BY r.updated_at DESC,r.account_id,r.id LIMIT 26 OFFSET ?8`)
   .bind(...context(account,now),body.arcId||null,body.status||null,body.offset??0),
  db.prepare(`SELECT status,count(*) AS total FROM asc_verification_requests WHERE ${activeWeb}
   AND status IN ('pending','reviewing','additional_information') GROUP BY status`).bind(...context(account,now)),
  db.prepare(`SELECT total FROM asc_verification_blocked WHERE utc_day=?6 AND ${activeWeb}`)
   .bind(...context(account,now),Math.floor(now/day)),
  db.prepare(`SELECT account_id AS arcId,request_id AS requestId,actor_id AS actorId,action,status,message,happened_at AS at
   FROM asc_verification_history WHERE ${activeWeb} AND (?6 IS NULL OR account_id=?6)
   ORDER BY happened_at DESC,revision DESC LIMIT 40`).bind(...context(account,now),body.arcId||null),
 ]);
 const rows = queue.results || [];
 return {requests:rows.slice(0,25),hasMore:rows.length>25,counts:Object.fromEntries((counts.results||[]).map(r=>[r.status,r.total])),
  spamBlockedToday:stats.results?.[0]?.total||0,events:events.results||[]};
}

// Public profile data provides consistency only. No public lookup of legacy records.
export async function checkVerificationProfile(db,account,now,env,body,fetcher) {
 if (!isVerificationFounder(account,env)) return null;
 if (Object.keys(body).length!==2 || typeof body.arcId!=='string' || !id.test(body.arcId)
   || typeof body.id!=='string' || !id.test(body.id)) return false;
 const row=await db.prepare(`SELECT roblox_user_id,roblox_username FROM asc_verification_requests
  WHERE account_id=?6 AND id=?7 AND ${activeWeb}`).bind(...context(account,now),body.arcId,body.id).first();
 if(!row)return false;
 try{
  const [profile]=await createRobloxPublicDirectory({fetchImpl:fetcher}).getByIds([row.roblox_user_id]);
  return {consistency:profile?.username.toLowerCase()===row.roblox_username.toLowerCase()?'match':'no_match'};
 }catch{
  return {consistency:'unavailable'};
 }
}

const transitions = Object.freeze({
 review:['reviewing',"'pending'"], more_info:['additional_information',"'pending','reviewing'"],
 approve:['approved',"'pending','reviewing'"], deny:['denied',"'pending','reviewing','additional_information'"],
 revoke:['revoked',"'approved'"], restrict:[null,activeStatuses+",'denied','revoked'"],
 lift_restriction:[null,activeStatuses+",'denied','revoked'"],
});
export function parseVerificationReview(body) {
 if (body.action !== 'verification_review' || !Object.hasOwn(transitions,body.decision)
   || typeof body.id !== 'string' || !id.test(body.id) || typeof body.arcId !== 'string' || !id.test(body.arcId)
   || !Number.isSafeInteger(body.revision) || body.revision < 1 || typeof body.message !== 'string'
   || body.message.length>1000 || !body.message.trim()
   || !Object.keys(body).every(k=>['action','id','arcId','revision','decision','message','duration','evidenceReviewed'].includes(k))) return null;
 const approval=body.decision==='approve';
 if(approval ? body.evidenceReviewed!==true : Object.hasOwn(body,'evidenceReviewed'))return null;
 const duration = body.decision==='restrict' ? body.duration : 0;
 if (body.decision==='restrict' ? ![3600,86400,604800].includes(duration) : (body.duration!==undefined && body.duration!==0))
  return null;
 return {action:body.action,id:body.id,arcId:body.arcId,revision:body.revision,decision:body.decision,
  message:body.message.trim(),duration,...(approval?{evidenceReviewed:true}:{})};
}

export async function reviewVerification(db, account, flow, credential, now, env, input) {
 if (!isVerificationFounder(account,env) || input.arcId===account.id
   || (input.decision==='approve'&&input.evidenceReviewed!==true)) return false;
 const [target, from] = transitions[input.decision];
 const restriction = input.decision==='restrict' ? now+input.duration : null;
 const changed = await db.prepare(`UPDATE OR IGNORE asc_verification_requests SET
  status=COALESCE(?6,status),revision=revision+1,updated_at=?4,actor_id=?1,last_action=?7,public_message=?8,
  denied_at=CASE WHEN ?6='denied' THEN ?4 ELSE denied_at END,
  restricted_until=CASE WHEN ?7 IN ('restrict','lift_restriction') THEN ?9 ELSE restricted_until END
  WHERE account_id=?10 AND id=?11 AND revision=?12 AND status IN (${from}) AND ${activeWeb}
  AND EXISTS(SELECT 1 FROM asc_accounts WHERE id=?10 AND status='normal')
  AND NOT EXISTS(SELECT 1 FROM asc_account_deletions WHERE account_id=?10)
  AND (?7<>'more_info' OR followups<3)
  AND (?7<>'restrict' OR COALESCE(restricted_until,0)<?9)
  AND (?7<>'lift_restriction' OR restricted_until>?4)
  AND (?7 NOT IN ('restrict','lift_restriction') OR revision<100) RETURNING id`)
  .bind(...context({...account,epoch:flow.epoch},now,credential),target,input.decision,input.message,restriction,
    input.arcId,input.id,input.revision).first();
 return Boolean(changed);
}

export async function followupVerification(db,account,now,body) {
 if (typeof body.id !== 'string' || !id.test(body.id) || !Number.isSafeInteger(body.revision) || body.revision<1
   || typeof body.message !== 'string' || !body.message.trim() || body.message.length>1000
   || !Object.keys(body).every(k=>['id','revision','message'].includes(k))) return null;
 const changed = await db.prepare(`UPDATE asc_verification_requests SET status='reviewing',followups=followups+1,
  revision=revision+1,updated_at=?4,actor_id=?1,last_action='followup',public_message=?8
  WHERE account_id=?1 AND id=?6 AND revision=?7 AND status='additional_information'
  AND followups<3 AND ${activeWeb} RETURNING id`)
  .bind(...context(account,now),body.id,body.revision,body.message.trim()).first();
 return Boolean(changed);
}

export async function purgeVerification(db,now) {
 await db.batch([
  db.prepare(`DELETE FROM asc_verification_requests WHERE status IN ('denied','revoked')
   AND updated_at<? AND COALESCE(restricted_until,0)<=?`).bind(now-180*day,now),
  db.prepare('DELETE FROM asc_verification_blocked WHERE utc_day<?').bind(Math.floor(now/day)-30),
 ]);
}
