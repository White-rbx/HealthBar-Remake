// Protected owner requests and separately gated moderator review. No shared reader.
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

export function profileModerationEnabled(env){
 return profileReviewEnabled(env)&&env.ASC_ACCOUNT_PROFILE_MODERATION==='isolated-qa-enabled';
}
const uuid=/^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
export function parseReviewDecision(body){
 if(!body||typeof body!=='object'||Array.isArray(body)||Object.keys(body).length!==3||
 body.action!=='review_profile'||typeof body.requestId!=='string'||!uuid.test(body.requestId)||
 !['approved','denied'].includes(body.decision))return null;
 return {action:'review_profile',requestId:body.requestId,decision:body.decision};
}
const moderatorActive="EXISTS (SELECT 1 FROM asc_account_sessions s JOIN asc_accounts a ON a.id=s.account_id WHERE s.id=? AND s.account_id=? AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>? AND a.status='normal')";
const pendingMatch="r.decision='pending' AND a.status='normal' AND v.listed=1 AND v.appearance=1 AND r.nickname IS a.nickname AND r.profile_image IS a.profile_image AND r.banner_image IS a.banner_image AND r.banner_color IS a.banner_color AND r.bio IS COALESCE(b.bio,'')";
function moderatorAllowed(account,env,now){
 return profileModerationEnabled(env)&&account?.status==='normal'&&typeof account.id==='string'&&
 typeof account.session_id==='string'&&Number.isSafeInteger(now)&&now>=0&&
 typeof env.ACCOUNT_MODERATOR_IDS==='string'&&env.ACCOUNT_MODERATOR_IDS.split(',').includes(account.id);
}
function thumbnail(value){
 if(typeof value!=='string'||value.length>400)return null;
 try{const u=new URL(value);return u.protocol==='https:'&&/^[a-z0-9-]+\\.rbxcdn\\.com$/i.test(u.hostname)&&!u.username&&!u.password&&!u.port&&!u.hash?u.href:null;}catch{return null;}
}
export async function moderatorProfileQueue(db,account,now,env){
 if(!moderatorAllowed(account,env,now))return null;
 const result=await db.batch([
  db.prepare("SELECT 1 AS active WHERE "+moderatorActive).bind(account.session_id,account.id,now),
  db.prepare(`
   SELECT r.request_id AS requestId,r.nickname,r.bio,r.profile_image AS image,r.banner_image AS banner,
    r.banner_color AS bannerColor,a.profile_thumbnail AS imageThumbnail,a.banner_thumbnail AS bannerThumbnail
   FROM asc_account_profile_review r JOIN asc_accounts a ON a.id=r.account_id
   JOIN asc_account_leaderboard_visibility v ON v.account_id=a.id
   LEFT JOIN asc_account_profile_bio_draft b ON b.account_id=a.id
   WHERE r.account_id<>? AND ${pendingMatch} AND ${moderatorActive}
   ORDER BY r.submitted_at,r.request_id LIMIT 30
  `).bind(account.id,account.session_id,account.id,now)
 ]);
 if(!result[0]?.results?.length)return null;
 return (result[1]?.results||[]).map(row=>({...row,imageThumbnail:thumbnail(row.imageThumbnail),bannerThumbnail:thumbnail(row.bannerThumbnail)}));
}
// Called only after the dedicated, single-use user-verified Passkey challenge.
export async function applyProfileReviewDecision(db,account,action,now,env){
 if(!moderatorAllowed(account,env,now)||!parseReviewDecision(action))return false;
 const result=await db.prepare(`
  UPDATE asc_account_profile_review SET decision=?
  WHERE request_id=? AND account_id<>? AND decision='pending' AND ${moderatorActive}
   AND EXISTS(SELECT 1 FROM asc_account_profile_review r JOIN asc_accounts a ON a.id=r.account_id
    JOIN asc_account_leaderboard_visibility v ON v.account_id=a.id
    LEFT JOIN asc_account_profile_bio_draft b ON b.account_id=a.id
    WHERE r.request_id=? AND ${pendingMatch})
  RETURNING request_id
 `).bind(action.decision,action.requestId,account.id,account.session_id,account.id,now,action.requestId).first();
 return Boolean(result);
}
