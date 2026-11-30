import {achievements} from './achievements-candidate.mjs';
import {accountSecurityEnabled} from './account-security.mjs';

const badge='special_legacy_account';
const awardIds=new Set(achievements.filter(a=>a.id!==badge).map(a=>a.id));
const day=t=>Math.floor(t/86400);
const revision=v=>typeof v==='string'&&/^[a-f0-9]{64}$/.test(v);
const statusRank={normal:0,restricted_mode:1,banned:2};
const epochSeconds=v=>Number.isSafeInteger(v)&&v>=0;
export const cutoffValue=env=>/^[1-9][0-9]{9}$/.test(env.ASC_LEGACY_CUTOFF_UTC||'')?Number(env.ASC_LEGACY_CUTOFF_UTC):null;
export const legacyEnabled=env=>accountSecurityEnabled(env)&&env.ASC_ACCOUNT_LEGACY==='isolated-qa-enabled';
export function readLegacyAction(body,env){
 if(!legacyEnabled(env))return null;
 if(body.action==='link_roblox'&&Object.keys(body).length===2&&body.consent===true)
  return {action:'link_roblox',consent:true};
 if(body.action==='migrate_legacy'&&Object.keys(body).length===3&&body.confirm===true&&revision(body.revision))
  return {action:'migrate_legacy',confirm:true,revision:body.revision};
 return null;
}

export const activeWeb=`EXISTS(SELECT 1 FROM asc_accounts a JOIN asc_account_sessions w ON w.account_id=a.id
 WHERE a.id=?1 AND a.epoch=?2 AND w.id=?3 AND w.scope='web' AND w.revoked_at IS NULL AND w.expires_at>?4
 AND NOT EXISTS(SELECT 1 FROM asc_account_deletions d WHERE d.account_id=a.id)
 AND (?5 IS NULL OR EXISTS(SELECT 1 FROM asc_account_passkeys p WHERE p.account_id=a.id AND p.credential_id=?5)))`;
const context=(a,now,key=null)=>[a.id,a.epoch,a.session_id,now,key];

export function planLegacy(snapshot,current,cutoff,now){
 const value=JSON.parse(snapshot.payload);
 if(!value||value.participation!=='historical_leaderboard'||!Object.hasOwn(statusRank,value.status)||
    !epochSeconds(snapshot.first_participation_at)||snapshot.first_participation_at>=cutoff||
    cutoff>now||!revision(snapshot.revision))return null;
 const before=t=>epochSeconds(t)&&t<cutoff;
 // Trusted snapshots carry a bounded list of UTC days with review evidence.
 if(!Array.isArray(value.days)||value.days.length>10000||value.days.some(d=>!epochSeconds(d)||(d+1)*86400>cutoff))return null;
 const days=[...new Set(value.days)].sort((a,b)=>a-b);
 const currentEnd=Number.isSafeInteger(current.last_day)?current.last_day:null;
 const legacyEnd=days.at(-1)??null;
 const end=currentEnd===null?legacyEnd:legacyEnd===null?currentEnd:Math.max(currentEnd,legacyEnd);
 const recorded=new Set(days);
 const nativeLength=currentEnd===null?0:Math.max(1,current.streak_days||0);
 let cursor=end;
 while(cursor!==null){
  if(currentEnd!==null&&cursor<=currentEnd&&cursor>currentEnd-nativeLength){cursor=currentEnd-nativeLength;continue;}
  if(!recorded.has(cursor))break;
  cursor--;
 }
 const mergedStreak=end===null?0:end-cursor;
 const usage=value.usageSeconds;
 if(usage!==null&&(!epochSeconds(usage)||usage>cutoff))return null;
 const previousUsage=current.usage_seconds||0;
 // A native account created at or after the cutoff cannot overlap an approved
 // pre-cutoff total. Otherwise fall back to the larger total.
 const usageMerge=usage===null?'native_only':current.account_created_at>=cutoff?'non_overlapping':'overlap_floor';
 const usageAfter=usageMerge==='non_overlapping'?previousUsage+usage:Math.max(previousUsage,usage??0);
 if(!epochSeconds(usageAfter))return null;
 if(!Array.isArray(value.awards)||value.awards.length>awardIds.size||value.awards.some(a=>!a||!awardIds.has(a.id)||!before(a.at)))return null;
 if(!Array.isArray(value.cases)||value.cases.length>1000||value.cases.some(c=>
  !c||!['feedback','appeal','bannedtoken'].includes(c.source)||!['feedback','violation','ban'].includes(c.kind)||!before(c.createdAt)||
  !['open','reviewing','approved','denied','closed'].includes(c.status)||typeof c.id!=='string'||!c.id||c.id.length>160||
  typeof c.reason!=='string'||!c.reason||c.reason.length>1500||
  (c.appeal!==null&&(typeof c.appeal!=='string'||c.appeal.length>2000))||
  (c.publicNote!==null&&(typeof c.publicNote!=='string'||c.publicNote.length>2000))))return null;
 if(new Set(value.cases.map(c=>c.source+':'+c.id)).size!==value.cases.length||new Set(value.awards.map(a=>a.id)).size!==value.awards.length)return null;
 if(value.cases.some(c=>c.kind==='ban'&&['open','reviewing'].includes(c.status))&&value.status!=='banned')return null;
 return {
  days, usage, previousUsage, usageAfter, usageMerge, end, mergedStreak,
  currentStreak:end!==null&&end>=day(now)-1?mergedStreak:0,
  status:statusRank[value.status]>statusRank[current.status]?value.status:current.status,
  awards:value.awards,cases:value.cases,
 };
}

async function readState(db,account,now,cutoff){
 return db.prepare(`SELECT a.status,a.created_at AS account_created_at,l.subject,m.imported_at,
 s.revision,s.first_participation_at,s.source_ref,s.payload,t.usage_seconds,t.last_day,t.streak_days
 FROM asc_accounts a LEFT JOIN asc_account_verified_links l ON l.account_id=a.id AND l.provider='roblox_oidc'
 LEFT JOIN asc_account_legacy_snapshots s ON s.subject=l.subject AND s.approved=1 AND s.policy_cutoff=?6
  AND NOT EXISTS(SELECT 1 FROM asc_account_legacy_exclusions e WHERE e.subject=s.subject)
 LEFT JOIN asc_account_legacy_migrations m ON m.account_id=a.id
 LEFT JOIN asc_account_achievement_activity t ON t.account_id=a.id
 WHERE a.id=?1 AND ${activeWeb}`).bind(...context(account,now),cutoff).first();
}
export async function legacyPreview(db,account,now,env,linkAvailable){
 const cutoff=cutoffValue(env),row=await readState(db,account,now,cutoff);
 if(!row)return null;
 if(row.imported_at!==null)return {state:'already_migrated',linked:true,completedAt:row.imported_at,linkAvailable};
 if(!row.subject)return {state:linkAvailable?'not_linked':'unavailable',linked:false,linkAvailable};
 if(!cutoff||cutoff>now)return {state:'unavailable',linked:true,linkAvailable};
 if(!row.revision)return {state:'no_records',linked:true,linkAvailable};
 const plan=planLegacy(row,row,cutoff,now);
 if(!plan)return {state:'unavailable',linked:true,linkAvailable};
 return {state:'ready',linked:true,linkAvailable,revision:row.revision,preview:{
  usageAfter:plan.usageAfter,currentStreak:plan.currentStreak,
  activityDays:plan.days.length,earnedAwards:plan.awards.length,cases:plan.cases.length,status:plan.status,
 }};
}

export async function migrateLegacy(db,account,flow,credential,now,env,requestRevision){
 // Defensive entrypoint check: a direct internal call must not bypass the disabled feature or fresh credential context.
 if(!legacyEnabled(env)||typeof credential!=='string'||credential.length===0||!Number.isSafeInteger(flow?.epoch)||flow.epoch!==account?.epoch||!revision(requestRevision))return null;
 const cutoff=cutoffValue(env),row=await readState(db,account,now,cutoff);
 if(!cutoff||!row?.revision||row.revision!==requestRevision||row.imported_at!==null)return null;
 const p=planLegacy(row,row,cutoff,now);
 if(!p)return null;
 const guard=`EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE account_id=? AND subject=? AND imported_at=? AND revision=?)`;
 // Use an unpredictable operation stamp for ownership of this specific batch.
 // The receipt uses one row per ArcID and Roblox subject.
 const claim=crypto.randomUUID();
 const stamp=[account.id,row.subject,now,row.revision];
 const [inserted]=await db.batch([
  db.prepare(`INSERT INTO asc_account_legacy_migrations
   (account_id,subject,revision,cutoff,source_ref,imported_at,days_json,usage_floor,previous_usage,usage_after,streak_after,claim,usage_merge)
   SELECT ?1,?6,?7,?8,?9,?4,?10,?11,?12,?13,?14,?19,?20 WHERE ${activeWeb}
   AND EXISTS(SELECT 1 FROM asc_account_verified_links WHERE account_id=?1 AND subject=?6)
   AND EXISTS(SELECT 1 FROM asc_account_legacy_snapshots WHERE subject=?6 AND revision=?7 AND policy_cutoff=?8 AND approved=1)
   AND NOT EXISTS(SELECT 1 FROM asc_account_legacy_exclusions WHERE subject=?6)
   AND NOT EXISTS(SELECT 1 FROM json_each(?21) item JOIN asc_account_cases c
    ON c.legacy_source=json_extract(item.value,'$.source') AND c.legacy_id=json_extract(item.value,'$.id'))
   AND EXISTS(SELECT 1 FROM asc_accounts a LEFT JOIN asc_account_achievement_activity t ON t.account_id=a.id
    WHERE a.id=?1 AND a.status=?15 AND t.usage_seconds IS ?16 AND t.last_day IS ?17 AND t.streak_days IS ?18)
   ON CONFLICT DO NOTHING RETURNING imported_at`)
   .bind(...context({...account,epoch:flow.epoch},now,credential),row.subject,row.revision,cutoff,row.source_ref,
    JSON.stringify(p.days),p.usage,p.previousUsage,p.usageAfter,p.currentStreak,row.status,row.usage_seconds,row.last_day,row.streak_days,claim,p.usageMerge,JSON.stringify(p.cases)),
  db.prepare(`INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since,last_day,streak_days,usage_seconds)
   SELECT ?,0,?,?,?,? WHERE ${guard} AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE claim=?)
   ON CONFLICT(account_id) DO UPDATE SET usage_seconds=excluded.usage_seconds,last_day=excluded.last_day,streak_days=excluded.streak_days`)
   .bind(account.id,now,p.end,p.mergedStreak,p.usageAfter,...stamp,claim),
  db.prepare(`INSERT INTO asc_account_achievements(account_id,achievement_id,earned_at)
   SELECT ?,json_extract(value,'$.id'),json_extract(value,'$.at') FROM json_each(?) WHERE ${guard}
   AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE claim=?)
   ON CONFLICT(account_id,achievement_id) DO NOTHING`)
   .bind(account.id,JSON.stringify(p.awards),...stamp,claim),
  db.prepare(`INSERT INTO asc_account_cases(id,account_id,kind,status,reason,moderator_message,appeal,legacy_source,legacy_id,created_at)
   SELECT lower(hex(randomblob(16))),?,json_extract(value,'$.kind'),json_extract(value,'$.status'),json_extract(value,'$.reason'),
    COALESCE(json_extract(value,'$.publicNote'),''),json_extract(value,'$.appeal'),'reviewed_legacy',
    json_extract(value,'$.source')||':'||json_extract(value,'$.id'),json_extract(value,'$.createdAt')
   FROM json_each(?) WHERE ${guard} AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE claim=?)`)
   .bind(account.id,JSON.stringify(p.cases),...stamp,claim),
  db.prepare(`UPDATE asc_accounts SET status=?,epoch=epoch+1 WHERE id=? AND status<>? AND ${guard}
   AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE claim=?)`).bind(p.status,account.id,p.status,...stamp,claim),
  db.prepare(`UPDATE asc_account_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL AND ?<>?
   AND ${guard} AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations WHERE claim=?)`)
   .bind(now,account.id,p.status,row.status,...stamp,claim),
 ]);
 return inserted.results?.length?{state:'completed',completedAt:now,signedOut:p.status!==row.status}:null;
}
