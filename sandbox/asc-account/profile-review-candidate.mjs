// Protected owner request lifecycle. There is deliberately no shared reader,
// moderator route, or approval action in this release.
export function profileReviewEnabled(env){
 return env.ASC_ACCOUNT_MODE==='isolated-qa'&&env.ASC_ACCOUNT_AUTH_MODE==='passkey'&&
  env.ASC_ACCOUNT_ACHIEVEMENTS==='isolated-qa-enabled'&&
  env.ASC_ACCOUNT_LEADERBOARD_PREVIEW==='isolated-qa-enabled'&&
  env.ASC_ACCOUNT_PROFILE_BIO==='isolated-qa-enabled'&&
  env.ASC_ACCOUNT_PROFILE_REVIEW==='isolated-qa-enabled';
}
export function parseProfileReview(body){
 if(!body||typeof body!=='object'||Array.isArray(body))return undefined;
 const keys=Object.keys(body);
 if(!keys.length)return 'read';
 if(keys.length===1&&body.action==='withdraw')return 'withdraw';
 if(keys.length===2&&body.action==='submit'&&body.consent===true&&Object.hasOwn(body,'consent'))return 'submit';
 return undefined;
}
export async function ownProfileReview(db,account,now,operation='read'){
 if(!account||account.scope!=='web'||typeof account.id!=='string'||!account.id||
 typeof account.session_id!=='string'||!account.session_id||!Number.isSafeInteger(now)||now<0||
 !['read','submit','withdraw'].includes(operation))throw new TypeError('invalid verified context');
 const active="EXISTS (SELECT 1 FROM asc_account_sessions s WHERE s.id=? AND s.account_id=? AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>?)";
 const args=[account.session_id,account.id,now],stmts=[];
 if(operation==='submit'){
  stmts.push(db.prepare(`
   INSERT INTO asc_account_profile_review(account_id,request_id,nickname,profile_image,banner_image,banner_color,bio,submitted_at)
   SELECT a.id,?,a.nickname,a.profile_image,a.banner_image,a.banner_color,COALESCE(b.bio,''),?
   FROM asc_accounts a JOIN asc_account_leaderboard_visibility v ON v.account_id=a.id
   LEFT JOIN asc_account_profile_bio_draft b ON b.account_id=a.id
   WHERE a.id=? AND a.status='normal' AND v.listed=1 AND v.appearance=1 AND ${active}
   ON CONFLICT(account_id) DO NOTHING
  `).bind(crypto.randomUUID(),now,account.id,...args));
 }
 if(operation==='withdraw')stmts.push(db.prepare(
  "DELETE FROM asc_account_profile_review WHERE account_id=? AND "+active
 ).bind(account.id,...args));
 stmts.push(db.prepare(`
  SELECT CASE WHEN a.status='normal' AND v.listed=1 AND v.appearance=1 THEN 1 ELSE 0 END AS eligible,
   r.decision
  FROM asc_accounts a LEFT JOIN asc_account_leaderboard_visibility v ON v.account_id=a.id
  LEFT JOIN asc_account_profile_review r ON r.account_id=a.id
  WHERE a.id=? AND ${active}
 `).bind(account.id,...args));
 const result=await db.batch(stmts),row=result.at(-1)?.results?.[0];
 if(!row)return null;
 if(operation==='submit'&&!row.eligible)return {denied:true};
 return {eligible:row.eligible===1,state:row.eligible===1&&row.decision?row.decision:'not_submitted'};
}
