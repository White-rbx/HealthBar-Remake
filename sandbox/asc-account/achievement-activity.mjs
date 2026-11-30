import {achievements} from './achievements-candidate.mjs';

const maxGap = 35;
const minGap = 5;
const utcDay = now => Math.floor(now / 86400);
const activityAwards = achievements.filter(award => award.metric==='streakDays'||award.metric==='usageSeconds');

export function verifiedHeartbeatSequence(request, env) {
 if (env.ASC_PAIR_ACHIEVEMENT_ACTIVITY !== 'isolated-qa-enabled') return null;
 const secret = env.PAIR_ACTIVITY_PROOF;
 const proof = request.headers.get('X-ASC-Activity-Proof');
 const sequence = request.headers.get('X-ASC-Activity-Sequence');
 if (!/^[0-9a-f]{64}$/.test(secret || '') || !/^[0-9a-f]{64}$/.test(proof || '') ||
     !/^[1-9][0-9]{0,8}$/.test(sequence || '')) return null;
 // Equal-length, fixed-work comparison. This proof confers no account access.
 let diff = 0;
 for (let i = 0; i < 64; i++) diff |= secret.charCodeAt(i) ^ proof.charCodeAt(i);
 return diff === 0 ? Number(sequence) : null;
}

export async function recordVerifiedHeartbeat(db, digest, sequence, now) {
 const day = utcDay(now);
 // The existing bearer scope and expiry, account status, opt-in and sequence
 // are checked at write time. D1 runs the credit and cursor in one transaction.
 const eligible = `
  SELECT s.id,s.account_id,s.expires_at
  FROM asc_account_sessions s
  JOIN asc_accounts a ON a.id=s.account_id AND a.status='normal'
  JOIN asc_account_achievement_activity activity ON activity.account_id=s.account_id AND activity.opted_in=1
  LEFT JOIN asc_account_achievement_heartbeat h ON h.session_id=s.id
  WHERE s.digest=?1 AND s.scope='loader' AND s.revoked_at IS NULL AND s.expires_at>?2
  AND activity.consent_since<=?2
  AND (h.sequence IS NULL OR (h.sequence<?3 AND h.observed_at<?2))
 `;
 const track = db.prepare(`
  WITH eligible AS (${eligible}), observation AS (
   SELECT e.account_id,h.observed_at AS previous
   FROM eligible e LEFT JOIN asc_account_achievement_heartbeat h ON h.session_id=e.id
  )
  UPDATE asc_account_achievement_activity
  SET streak_days=CASE WHEN last_day=?4 THEN streak_days
                       WHEN last_day=?4-1 THEN streak_days+1 ELSE 1 END,
      last_day=?4,
      usage_seconds=usage_seconds+CASE
       WHEN (SELECT previous FROM observation)>=consent_since
        AND ?2-(SELECT previous FROM observation) BETWEEN ?5 AND ?6
       THEN MAX(0,?2-MAX((SELECT previous FROM observation),credited_through))
       ELSE 0 END,
      credited_through=CASE WHEN (SELECT previous FROM observation)>=consent_since
        AND ?2-(SELECT previous FROM observation) BETWEEN ?5 AND ?6
       THEN MAX(credited_through,?2) ELSE credited_through END
  WHERE account_id=(SELECT account_id FROM observation) AND (last_day IS NULL OR last_day<=?4)
 `).bind(digest, now, sequence, day, minGap, maxGap);
 const cursor = db.prepare(`
  WITH eligible AS (${eligible})
  INSERT INTO asc_account_achievement_heartbeat(session_id,sequence,observed_at,expires_at)
  SELECT id,?3,?2,expires_at FROM eligible WHERE changes()=1
  ON CONFLICT(session_id) DO UPDATE SET sequence=excluded.sequence,observed_at=excluded.observed_at
 `).bind(digest, now, sequence);
 const awards = db.prepare(`
  WITH catalog(achievement_id,metric,threshold) AS (VALUES ${activityAwards.map(()=>'(?,?,?)').join(',')})
  INSERT INTO asc_account_achievements(account_id,achievement_id,earned_at)
  SELECT activity.account_id,c.achievement_id,?
  FROM asc_account_achievement_heartbeat h
  JOIN asc_account_sessions s ON s.id=h.session_id
  JOIN asc_account_achievement_activity activity ON activity.account_id=s.account_id
  CROSS JOIN catalog c
  WHERE s.digest=? AND h.sequence=? AND h.observed_at=? AND changes()=1
  AND CASE WHEN c.metric='streakDays' THEN activity.streak_days ELSE activity.usage_seconds END>=c.threshold
  ON CONFLICT(account_id,achievement_id) DO NOTHING
 `).bind(...activityAwards.flatMap(a=>[a.id,a.metric,a.threshold]), now, digest, sequence, now);
 const cleanup = db.prepare(`
  DELETE FROM asc_account_achievement_heartbeat WHERE session_id IN (
   SELECT session_id FROM asc_account_achievement_heartbeat WHERE expires_at<=? ORDER BY expires_at LIMIT 50
  )
 `).bind(now);
 await db.batch([track, cursor, awards, cleanup]);
}

export async function ownAchievementActivity(db, account, now, optIn = null) {
 const active = `EXISTS (SELECT 1 FROM asc_account_sessions s WHERE s.id=? AND s.account_id=?
  AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>?)`;
 const session = [account.session_id, account.id, now];
 const statements = [];
 if (optIn !== null) {
  statements.push(db.prepare(`
   INSERT INTO asc_account_achievement_activity(account_id,opted_in,consent_since)
   SELECT id,?,? FROM asc_accounts WHERE id=? AND ${active} AND (?=0 OR status='normal')
   ON CONFLICT(account_id) DO UPDATE SET opted_in=excluded.opted_in,
    consent_since=CASE WHEN opted_in<>excluded.opted_in THEN excluded.consent_since ELSE consent_since END
   RETURNING opted_in
  `).bind(Number(optIn), now, account.id, ...session, Number(optIn)));
 }
 statements.push(db.prepare(`
  SELECT t.opted_in,t.last_day,t.streak_days,t.usage_seconds
  FROM asc_accounts a LEFT JOIN asc_account_achievement_activity t ON t.account_id=a.id
  WHERE a.id=? AND ${active}
 `).bind(account.id, ...session));
 const results = await db.batch(statements);
 const row = results.at(-1)?.results?.[0];
 if (!row) return null;
 if (optIn !== null && !results[0].results?.length) return {denied:true};
 return {
  trackActivity: row.opted_in === 1,
  currentStreak: row.last_day >= utcDay(now)-1 ? row.streak_days ?? 0 : 0,
  observedSeconds: row.usage_seconds ?? 0,
 };
}
