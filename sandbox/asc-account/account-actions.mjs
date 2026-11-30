import {awardFeedbackEvent,feedbackAchievementsEnabled} from './achievements-storage-candidate.mjs';

const uuid = /^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$/;
const activeWeb = `
 SELECT 1 FROM asc_account_sessions s JOIN asc_accounts a ON a.id=s.account_id
 WHERE s.id=? AND s.account_id=? AND s.scope='web' AND s.revoked_at IS NULL
 AND s.expires_at>?`;
const memberSession = `EXISTS (${activeWeb} AND a.status<>'banned')`;
const moderatorSession = `EXISTS (${activeWeb} AND a.status='normal')`;

export function mayModerate(account, env) {
 return account.status === 'normal' && typeof env.ACCOUNT_MODERATOR_IDS === 'string'
  && env.ACCOUNT_MODERATOR_IDS.split(',').includes(account.id);
}

// A feedback-only role never grants account sanctions or appeal access.
export function mayReviewFeedback(account, env) {
 return account.status === 'normal' && env.ASC_ACCOUNT_MODE === 'isolated-qa'
  && env.ASC_ACCOUNT_AUTH_MODE === 'passkey' && typeof env.ACCOUNT_FEEDBACK_MODERATOR_IDS === 'string'
  && env.ACCOUNT_FEEDBACK_MODERATOR_IDS.split(',').includes(account.id);
}
export const mayReviewCases = (account,env) => mayModerate(account,env)||mayReviewFeedback(account,env);
export function mayExecuteAction(account,action,env) {
 return action==='revoke_session'||(action==='review_case'&&mayReviewCases(account,env))
  ||(action==='set_status'&&mayModerate(account,env));
}
const reviewableCase = `c.status='reviewing' AND c.account_id<>?
 AND (?=1 OR (c.kind='feedback' AND c.legacy_source IS NULL AND c.legacy_id IS NULL
 AND EXISTS (SELECT 1 FROM asc_account_feedback_details f WHERE f.case_id=c.id)))
 AND ${moderatorSession}`;
const reviewArgs = (account,now,env) => [account.id,Number(mayModerate(account,env)),account.session_id,account.id,now];
const reviewTopic = '(SELECT f.topic FROM asc_account_feedback_details f WHERE f.case_id=c.id)';
export async function reviewCaseSnapshot(db,account,caseId,now,env) {
 if(!mayReviewCases(account,env))return null;
 return await db.prepare(`SELECT c.account_id AS owner,c.kind,c.reason,c.appeal,${reviewTopic} AS topic
  FROM asc_account_cases c WHERE c.id=? AND ${reviewableCase}`)
  .bind(caseId,...reviewArgs(account,now,env)).first();
}
export async function moderatorCaseQueue(db,account,now,env,countOnly=false) {
 if(!mayReviewCases(account,env))return null;
 const args=reviewArgs(account,now,env);
 if(countOnly){
  const {total}=await db.prepare(`SELECT COUNT(*) AS total FROM asc_account_cases c WHERE ${reviewableCase}`).bind(...args).first();
  return {total};
 }
 const rows=(await db.prepare(`SELECT c.id,c.account_id AS arcId,c.kind,c.reason,c.appeal,
  c.created_at AS createdAt,${reviewTopic} AS topic,COUNT(*) OVER () AS total
  FROM asc_account_cases c WHERE ${reviewableCase} ORDER BY c.created_at DESC,c.id DESC LIMIT 100`)
  .bind(...args).all()).results||[];
 const full=mayModerate(account,env);
 return {total:rows[0]?.total??0,cases:rows.map(({total,arcId,...row})=>full?{...row,arcId}:row)};
}

export function readAction(body) {
 if (body.action === 'revoke_session' && typeof body.id === 'string' && uuid.test(body.id)) {
  return {action:body.action, id:body.id};
 }
 if (typeof body.message !== 'string' || body.message.length > 2000) return null;
 if (body.action === 'review_case' && typeof body.caseId === 'string' && uuid.test(body.caseId)
   && ['approved','denied'].includes(body.decision)) {
  return {action:body.action, caseId:body.caseId, decision:body.decision, message:body.message};
 }
 if (body.action === 'set_status' && typeof body.target === 'string' && uuid.test(body.target)
   && ['normal','restricted_mode','banned'].includes(body.status)
   && typeof body.reason === 'string' && body.reason.trim() && body.reason.length <= 1500) {
  return {action:body.action, target:body.target, status:body.status, reason:body.reason.trim(), message:body.message};
 }
 return null;
}

export async function executeAction(db, account, action, now, env) {
 const actor = [account.session_id, account.id, now];
 if (action.action === 'revoke_session') {
  // The separately supported logout operation handles the current browser.
  if (action.id === account.session_id) return false;
  return Boolean(await db.prepare(`
   UPDATE asc_account_sessions SET revoked_at=?
   WHERE id=? AND account_id=? AND scope IN ('web','loader')
   AND revoked_at IS NULL AND expires_at>? AND EXISTS (${activeWeb})
   RETURNING id
  `).bind(now, action.id, account.id, now, ...actor).first());
 }
 if (!mayExecuteAction(account,action.action,env)) return false;
 if (action.action === 'review_case') {
  // The server stores this snapshot in the single-use Passkey challenge.
  const snapshot=action.snapshot;
  if(!snapshot||typeof snapshot.owner!=='string'||!['approved','denied'].includes(action.decision))return false;
  const statement = db.prepare(`
   UPDATE asc_account_cases AS c SET status=?,moderator_message=?
   WHERE c.id=? AND ${reviewableCase}
    AND c.account_id IS ? AND c.kind IS ? AND c.reason IS ? AND c.appeal IS ? AND ${reviewTopic} IS ?
   RETURNING id
  `).bind(action.decision,action.message,action.caseId,...reviewArgs(account,now,env),
   snapshot.owner,snapshot.kind,snapshot.reason,snapshot.appeal,snapshot.topic);
  if (action.decision !== 'approved' || !feedbackAchievementsEnabled(env)) return Boolean(await statement.first());
  const [reviewed] = await db.batch([statement,awardFeedbackEvent(db,action.caseId,now,true)]);
  return Boolean(reviewed.results?.length);
 }
 if (action.action !== 'set_status') return false;
 const kind = action.status === 'banned' ? 'ban' : 'violation';
 const [update] = await db.batch([
  db.prepare(`
   UPDATE asc_accounts SET status=? WHERE id=? AND status<>? AND ${moderatorSession} RETURNING id
  `).bind(action.status, action.target, action.status, ...actor),
  db.prepare(`
   INSERT INTO asc_account_cases(id,account_id,kind,reason,moderator_message,created_at)
   SELECT ?,id,?,?,?,? FROM asc_accounts WHERE id=? AND changes()=1 AND ?<>'normal'
  `).bind(crypto.randomUUID(), kind, action.reason, action.message, now, action.target, action.status),
 ]);
 return Boolean(update.results?.length);
}

export function feedbackInput(body) {
 if (typeof body.topic !== 'string' || typeof body.description !== 'string') return null;
 const topic = body.topic.trim(), description = body.description.trim();
 if (topic.length < 3 || topic.length > 50 || description.length < 50 || description.length > 1500) return null;
 return {topic, description};
}

export async function submitAccountFeedback(db, account, input, now, achievementsEnabled = false) {
 const id = crypto.randomUUID();
 const [created] = await db.batch([
  db.prepare(`
   INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at)
   SELECT ?,?,'feedback','reviewing',?,? WHERE ${memberSession} RETURNING id
  `).bind(id, account.id, input.description, now, account.session_id, account.id, now),
  db.prepare(`
   INSERT INTO asc_account_feedback_details(case_id,topic)
   SELECT id,? FROM asc_account_cases WHERE id=? AND changes()=1
  `).bind(input.topic, id),
  ...(achievementsEnabled?[awardFeedbackEvent(db,id,now,false)]:[]),
 ]);
 return created.results?.[0]?.id;
}

export async function manageAccountFeedback(db, account, body, now) {
 if (typeof body.id !== 'string' || !uuid.test(body.id)) return null;
 const input = body.action === 'edit' ? feedbackInput(body) : null;
 if (!input && body.action !== 'remove') return null;
 const [updated] = await db.batch([
  db.prepare(`
   UPDATE asc_account_cases SET status=?,reason=COALESCE(?,reason)
   WHERE id=? AND account_id=? AND kind='feedback' AND status='reviewing'
   AND EXISTS (SELECT 1 FROM asc_account_feedback_details WHERE case_id=?)
   AND ${memberSession} RETURNING id
  `).bind(input ? 'reviewing' : 'closed', input?.description ?? null, body.id, account.id,
    body.id, account.session_id, account.id, now),
  db.prepare(`
   UPDATE asc_account_feedback_details SET topic=?
   WHERE case_id=? AND changes()=1 AND ? IS NOT NULL
  `).bind(input?.topic ?? null, body.id, input?.topic ?? null),
 ]);
 return Boolean(updated.results?.length);
}
