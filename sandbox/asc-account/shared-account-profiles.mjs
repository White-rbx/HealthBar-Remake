import {projectCompactCard,thumbnail} from './leaderboard-visibility-candidate.mjs';
import {parseBioDraft} from './profile-bio-draft-candidate.mjs';
import {reviewedFieldsMatch} from './profile-review-candidate.mjs';

export const profileKeyValid = key => typeof key === 'string' && /^[a-f0-9]{32}$/.test(key);
export const reportReasonValid = reason => ['personal_information','inappropriate_content','other'].includes(reason);
const activeViewer = `EXISTS (
 SELECT 1 FROM asc_account_sessions session JOIN asc_accounts viewer ON viewer.id=session.account_id
 WHERE session.id=? AND viewer.id=? AND session.scope='web' AND session.revoked_at IS NULL
 AND session.expires_at>? AND viewer.status='normal'
)`;
const reviewedSource = `asc_account_profile_review r
 JOIN asc_accounts a ON a.id=r.account_id
 JOIN asc_account_leaderboard_visibility v ON v.account_id=a.id
 LEFT JOIN asc_account_profile_bio_draft b ON b.account_id=a.id`;
const eligible = `r.decision='approved' AND ${reviewedFieldsMatch}`;
const safeText = value => typeof value === 'string' && parseBioDraft({bio:value}) === value;
const sessionArgs = (account,now) => [account.session_id,account.id,now];

export async function ownProfileSharing(db,account,now,operation){
 const session = sessionArgs(account,now);
 const stmts=[];
 if(operation==='share'){
  // Recheck the exact snapshot inside the write after validating its text.
  const snapshot=await db.prepare(`
   SELECT r.request_id,r.nickname,r.bio FROM ${reviewedSource}
   WHERE r.account_id=? AND ${eligible} AND ${activeViewer}
  `).bind(account.id,...session).first();
  if(!snapshot||!safeText(snapshot.nickname)||!safeText(snapshot.bio))return {denied:true};
  stmts.push(db.prepare(`
   INSERT INTO asc_account_profile_shares(request_id,profile_key,shared_at)
   SELECT r.request_id,?,? FROM ${reviewedSource}
   WHERE r.account_id=? AND r.request_id=? AND ${eligible} AND ${activeViewer}
   ON CONFLICT(request_id) DO NOTHING
  `).bind(crypto.randomUUID().replaceAll('-',''),now,account.id,snapshot.request_id,...session));
 }
 if(operation==='unshare')stmts.push(db.prepare(`
  DELETE FROM asc_account_profile_shares WHERE request_id IN
   (SELECT request_id FROM asc_account_profile_review WHERE account_id=?)
  AND ${activeViewer}
 `).bind(account.id,...session));
 stmts.push(db.prepare(`
  SELECT EXISTS (
   SELECT 1 FROM ${reviewedSource} WHERE r.account_id=? AND ${eligible}
  ) AS eligible, EXISTS (
   SELECT 1 FROM ${reviewedSource} JOIN asc_account_profile_shares share ON share.request_id=r.request_id
   WHERE r.account_id=? AND ${eligible}
  ) AS shared WHERE ${activeViewer}
 `).bind(account.id,account.id,...session));
 const row=(await db.batch(stmts)).at(-1)?.results?.[0];
 if(!row)return null;
 if(operation==='share'&&row.shared!==1)return {denied:true};
 return {eligible:row.eligible===1,shared:row.shared===1};
}

export async function readSharedProfiles(db,account,now,profileKey=null,includeLegacy=false){
 const session=sessionArgs(account,now);
 const [viewer,list]=await db.batch([
  db.prepare("SELECT 1 AS active WHERE "+activeViewer).bind(...session),
  db.prepare(`
   SELECT share.profile_key,r.nickname,r.bio,r.profile_image,r.banner_image,r.banner_color,
    a.profile_thumbnail,a.banner_thumbnail,a.status,v.listed,v.appearance,v.badges,
    r.account_id<>? AS canReport,
    (SELECT json_group_array(award.achievement_id) FROM asc_account_achievements award
     WHERE award.account_id=r.account_id AND v.badges=1
     AND award.achievement_id IN ('feedback_first_sent','feedback_approved_five')) AS awardIds,
    ${includeLegacy?"(v.badges=1 AND EXISTS(SELECT 1 FROM asc_account_legacy_migrations m WHERE m.account_id=r.account_id))":"0"} AS legacyAward
   FROM ${reviewedSource} JOIN asc_account_profile_shares share ON share.request_id=r.request_id
   WHERE ${eligible} AND ${activeViewer}
   AND NOT EXISTS (SELECT 1 FROM asc_account_profile_reports report
    WHERE report.request_id=r.request_id AND report.reporter_id=?)
   AND (? IS NULL OR share.profile_key=?)
   ORDER BY r.nickname COLLATE NOCASE,share.profile_key LIMIT 30
  `).bind(account.id,...session,account.id,profileKey,profileKey),
 ]);
 if(!viewer.results?.length)return null;
 const profiles=[];
 for(const row of list.results||[]){
  if(!safeText(row.nickname)||!safeText(row.bio))continue;
  const awards=JSON.parse(row.awardIds).map(achievement_id=>({achievement_id}));
  if(row.legacyAward===1)awards.push({achievement_id:'special_legacy_account'});
  const card=projectCompactCard(row,awards);
  if(!card)continue;
  profiles.push({
   profileKey:row.profile_key,nickname:card.nickname,bannerColor:card.bannerColor,
   imageThumbnail:card.image?thumbnail(row.profile_thumbnail):null,
   bannerThumbnail:card.banner?thumbnail(row.banner_thumbnail):null,
   achievements:card.achievements,canReport:row.canReport===1,
   ...(profileKey===null?{}:{bio:row.bio}),
  });
 }
 return profiles;
}

export async function reportSharedProfile(db,account,now,profileKey,reason){
 const result=await db.prepare(`
  INSERT INTO asc_account_profile_reports(request_id,reporter_id,reason,created_at)
  SELECT r.request_id,?,?,? FROM ${reviewedSource}
  JOIN asc_account_profile_shares share ON share.request_id=r.request_id
  WHERE share.profile_key=? AND r.account_id<>? AND ${eligible} AND ${activeViewer}
  ON CONFLICT(request_id,reporter_id) DO NOTHING
  RETURNING id
 `).bind(account.id,reason,now,profileKey,account.id,...sessionArgs(account,now)).first();
 return Boolean(result);
}
