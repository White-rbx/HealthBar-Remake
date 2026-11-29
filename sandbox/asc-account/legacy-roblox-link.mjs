import {createOidcSandbox,OIDC} from '../stage16-81-roblox-oidc-sandbox.mjs';
import {activeWeb,cutoffValue,legacyEnabled} from './legacy-account.mjs';
import {sha} from './security.mjs';

export const callbackPath='/oauth/roblox/callback';
export const robloxLinkAvailable=env=>legacyEnabled(env)&&env.ASC_LEGACY_ROBLOX_PROVIDER==='approved-staging'&&
 /^[1-9][0-9]{4,30}$/.test(env.ASC_ROBLOX_OAUTH_CLIENT_ID||'')&&
 typeof env.ASC_ROBLOX_OAUTH_CLIENT_SECRET==='string'&&env.ASC_ROBLOX_OAUTH_CLIENT_SECRET.length>=16;

export function legacyRobloxLink({env,origin,clock,fetcher}){
 const db=env.ACCOUNT_DB;
 const redirectUri=origin+callbackPath;
 let initiating=null;
 let consumed=null;
 async function json(url,options){
  const res=await fetcher(url,{...options,redirect:'error',signal:AbortSignal.timeout(7000)});
  if(!res.ok)throw Error('Roblox verification unavailable');
  const reader=res.body?.getReader();
  if(!reader)throw Error('Roblox verification unavailable');
  const decoder=new TextDecoder();
  let bytes=0,text='';
  try{
   for(;;){
    const {value,done}=await reader.read();
    if(done)break;
    bytes+=value.length;
    if(bytes>65536)throw Error('Roblox verification unavailable');
    text+=decoder.decode(value,{stream:true});
   }
   return JSON.parse(text+decoder.decode());
  } finally { await reader.cancel(); }
 }
 const service=createOidcSandbox({
  clientId:env.ASC_ROBLOX_OAUTH_CLIENT_ID,redirectUri,clock:()=>clock()*1000,
  pendingStore:{
   async put(state,data){
    const {account,epoch,credential}=initiating,now=clock();
    const saved=await db.prepare(`INSERT INTO asc_account_legacy_oauth
     (state_hash,account_id,web_session_id,credential_id,epoch,transaction_json,expires_at)
     SELECT ?6,?1,?3,?5,?2,?7,?8 WHERE ${activeWeb}
     AND NOT EXISTS(SELECT 1 FROM asc_account_verified_links WHERE account_id=?1) RETURNING state_hash`)
     .bind(account.id,epoch,account.session_id,now,credential,await sha(state),JSON.stringify(data),data.expiresAt).first();
    if(!saved)throw Error('Roblox verification unavailable');
   },
   async take(state){
    consumed=await db.prepare(`DELETE FROM asc_account_legacy_oauth WHERE state_hash=? AND expires_at>?
     RETURNING account_id,epoch,web_session_id,credential_id,transaction_json`).bind(await sha(state),clock()).first();
    return consumed?JSON.parse(consumed.transaction_json):null;
   },
  },
  sessionStore:{
   async put(_hash,principal){
    // Reuse the verified OIDC principal without issuing a second browser login.
    if(!consumed||principal?.verified!==true||principal.method!=='roblox_oidc')throw Error('Roblox verification unavailable');
    const {account_id,epoch,web_session_id,credential_id}=consumed;
    const now=clock();
    const [linked]=await db.batch([
     db.prepare(`INSERT INTO asc_account_verified_links(provider,subject,account_id,verified_at)
      SELECT 'roblox_oidc',?6,?1,?4 WHERE ${activeWeb}
      ON CONFLICT DO NOTHING RETURNING account_id`)
      .bind(account_id,epoch,web_session_id,now,credential_id,principal.sub),
     // Synchronize an authoritative stronger sanction before linking can confer any benefit.
     db.prepare(`WITH sanction AS (
      SELECT json_extract(payload,'$.status') AS next FROM asc_account_legacy_snapshots
      WHERE subject=? AND approved=1 AND policy_cutoff=? AND first_participation_at<policy_cutoff
     ) UPDATE asc_accounts SET status=(SELECT next FROM sanction),epoch=epoch+1
      WHERE id=? AND changes()=1 AND ((SELECT next FROM sanction)='banned' AND status<>'banned'
       OR (SELECT next FROM sanction)='restricted_mode' AND status='normal')`)
      .bind(principal.sub,cutoffValue(env),account_id),
     db.prepare('UPDATE asc_account_sessions SET revoked_at=? WHERE account_id=? AND revoked_at IS NULL AND changes()=1')
      .bind(now,account_id),
    ]);
    if(!linked.results?.length)throw Error('Roblox verification unavailable');
   },
   get:async()=>null,delete:async()=>{},
  },
  exchangeCode:({clientId,code,codeVerifier})=>json(OIDC.token,{
   method:'POST',body:new URLSearchParams({grant_type:'authorization_code',client_id:clientId,
    client_secret:env.ASC_ROBLOX_OAUTH_CLIENT_SECRET,redirect_uri:redirectUri,code,code_verifier:codeVerifier}),
  }),
  getRobloxJwks:()=>json(OIDC.jwks,{}),
 });
 return {
  async start(account,epoch,credential){
   initiating={account,epoch,credential};
   // Opportunistically discard expired adapter transactions.
   await pruneLegacyOAuth(db,clock());
   const started=await service.start();
   return {authorizationUrl:started.authorizationUrl,flowCookie:started.setCookie};
  },
  async callback(request){
   const query=new URL(request.url).searchParams;
   if([...query.keys()].length!==2||query.getAll('state').length!==1||query.getAll('code').length!==1)return false;
   const state=query.get('state'),code=query.get('code');
   if(!state||!code||code.length>2048)return false;
   const result=await service.callback({state,code,request});
   return result.clearFlowCookie;
  },
 };
}
export const pruneLegacyOAuth=(db,now)=>db.prepare(`DELETE FROM asc_account_legacy_oauth WHERE state_hash IN (
 SELECT state_hash FROM asc_account_legacy_oauth WHERE expires_at<=? ORDER BY expires_at LIMIT 100)`).bind(now).run();
