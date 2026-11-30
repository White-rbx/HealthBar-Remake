// Isolated QA only: no public endpoint and no client-provided counters.
// The caller must obtain accountId from a verified account context.
import {achievements,legacyAward} from './achievements-candidate.mjs';
const feedbackAwards=achievements.filter(a=>a.category==='Feedback');
export const feedbackAchievementsEnabled=env=>env.ASC_ACCOUNT_MODE==='isolated-qa'&&
 env.ASC_ACCOUNT_AUTH_MODE==='passkey'&&env.ASC_ACCOUNT_ACHIEVEMENTS==='isolated-qa-enabled';

// Enqueue immediately after the successful, authenticated event within its
// existing D1 batch. The case is the only source of the award recipient.
export function awardFeedbackEvent(db,caseId,now,approved){
 const award=feedbackAwards.find(a=>(a.metric==='feedbackApproved')===approved);
 return db.prepare(`
  INSERT INTO asc_account_achievements(account_id,achievement_id,earned_at)
  SELECT event.account_id,?,? FROM asc_account_cases event
  JOIN asc_account_feedback_details details ON details.case_id=event.id
  WHERE event.id=? AND event.kind='feedback' AND event.legacy_source IS NULL
    AND event.legacy_id IS NULL AND changes()=1
    AND (?=0 OR (event.status='approved' AND (
      SELECT COUNT(*) FROM asc_account_cases c JOIN asc_account_feedback_details f ON f.case_id=c.id
      WHERE c.account_id=event.account_id AND c.kind='feedback' AND c.status='approved'
      AND c.legacy_source IS NULL AND c.legacy_id IS NULL
    )>=?))
  ON CONFLICT(account_id,achievement_id) DO NOTHING
 `).bind(award.id,now,caseId,Number(approved),award.threshold);
}
export async function awardVerifiedFeedback(db,accountId,now){
 if(typeof accountId!=='string'||!accountId||!Number.isSafeInteger(now)||now<0)throw new TypeError('invalid verified account context');
 // Count account-native feedback rows with details. Unlinked legacy cases,
 // appeals, bans and client-reported numbers cannot grant these awards.
 // One D1 batch is atomic; the primary key prevents duplicate grants.
 return db.batch(feedbackAwards.map(a=>db.prepare(`
  INSERT INTO asc_account_achievements(account_id,achievement_id,earned_at)
  SELECT ?,?,? WHERE (
   SELECT COUNT(*) FROM asc_account_cases c
   JOIN asc_account_feedback_details f ON f.case_id=c.id
   WHERE c.account_id=? AND c.kind='feedback'
    AND c.legacy_source IS NULL AND c.legacy_id IS NULL
    AND (?=0 OR c.status='approved')
  )>=?
  ON CONFLICT(account_id,achievement_id) DO NOTHING
 `).bind(accountId,a.id,now,accountId,a.metric==='feedbackApproved'?1:0,a.threshold)));
}
export async function readAccountAchievements(db,accountId){
 if(typeof accountId!=='string'||!accountId)throw new TypeError('invalid verified account context');
 const rows=await db.prepare('SELECT achievement_id,earned_at FROM asc_account_achievements WHERE account_id=? ORDER BY earned_at,achievement_id').bind(accountId).all();
 const catalog=new Map(achievements.map(a=>[a.id,a]));
 return (rows.results||[]).filter(r=>catalog.has(r.achievement_id)).map(r=>({
  id:r.achievement_id,label:catalog.get(r.achievement_id).label,category:catalog.get(r.achievement_id).category,earnedAt:r.earned_at,
 }));
}

// Private, feature-gated MyAccount refresh. D1 batch serializes the session
// recheck, awards and read. No caller-provided account target or counters.
export async function refreshOwnAchievements(db,account,now,includeLegacy=false){
 if(!account||account.scope!=='web'||typeof account.id!=='string'||!account.id||
    typeof account.session_id!=='string'||!account.session_id||
    !Number.isSafeInteger(now)||now<0)throw new TypeError('invalid verified web context');
 const active=`EXISTS (SELECT 1 FROM asc_account_sessions s
   WHERE s.id=? AND s.account_id=? AND s.scope='web'
   AND s.revoked_at IS NULL AND s.expires_at>?)`;
 const grants=feedbackAwards.map(a=>db.prepare(`
  INSERT INTO asc_account_achievements(account_id,achievement_id,earned_at)
  SELECT ?,?,? WHERE ${active} AND (
    SELECT COUNT(*) FROM asc_account_cases c
    JOIN asc_account_feedback_details f ON f.case_id=c.id
    WHERE c.account_id=? AND c.kind='feedback'
    AND c.legacy_source IS NULL AND c.legacy_id IS NULL
    AND (?=0 OR c.status='approved')
  )>=?
  ON CONFLICT(account_id,achievement_id) DO NOTHING
 `).bind(account.id,a.id,now,account.session_id,account.id,now,account.id,a.metric==='feedbackApproved'?1:0,a.threshold));
 const read=db.prepare(`
  SELECT a.achievement_id,a.earned_at FROM asc_account_sessions s
  LEFT JOIN asc_account_achievements a ON a.account_id=s.account_id
  WHERE s.id=? AND s.account_id=? AND s.scope='web'
   AND s.revoked_at IS NULL AND s.expires_at>?
  ORDER BY a.earned_at,a.achievement_id
 `).bind(account.session_id,account.id,now);
 const legacy=includeLegacy?[db.prepare(`SELECT imported_at FROM asc_account_legacy_migrations WHERE account_id=? AND ${active}`)
  .bind(account.id,account.session_id,account.id,now)]:[];
 const result=await db.batch([...grants,read,...legacy]);
 const rows=result[grants.length]?.results||[];
 if(!rows.length)return null;
 const catalog=new Map(achievements.map(a=>[a.id,a]));
 const earned=rows.filter(r=>r.achievement_id!==legacyAward.id&&catalog.has(r.achievement_id)).map(r=>({
  id:r.achievement_id,label:catalog.get(r.achievement_id).label,
  category:catalog.get(r.achievement_id).category,earnedAt:r.earned_at,
 }));
 const migrated=includeLegacy&&result.at(-1)?.results?.[0];
 if(migrated)earned.push({id:legacyAward.id,label:legacyAward.label,category:legacyAward.category,earnedAt:migrated.imported_at});
 return earned;
}
