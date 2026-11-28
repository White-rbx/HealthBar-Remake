// Private owner-only Bio. Do not add to the shared card projection.
export function parseBioDraft(body){
 if(!body||typeof body!=='object'||Array.isArray(body))return undefined;
 const keys=Object.keys(body);
 if(!keys.length)return null;
 if(keys.length!==1||!Object.hasOwn(body,'bio')||typeof body.bio!=='string')return undefined;
 const bio=body.bio.normalize('NFC').replace(/\r\n?/g,'\n').trim();
 if(Array.from(bio).length>200||/[\u0000-\u0009\u000b-\u001f\u007f-\u009f\u202a-\u202e\u2066-\u2069]/u.test(bio))return undefined;
 // Basic contact screening only; not a complete moderation or PII detector.
 if(/(?:https?:|www\.|[a-z0-9-]+\.(?:com|net|org|gg|io|me|th)\b|@|(?:\d[\s().+-]*){7,})/iu.test(bio))return undefined;
 return bio;
}
export async function ownBioDraft(db,account,now,change=null){
 if(!account||account.scope!=='web'||typeof account.id!=='string'||!account.id||
 typeof account.session_id!=='string'||!account.session_id||!Number.isSafeInteger(now)||now<0)throw new TypeError('invalid verified session');
 if(change!==null&&(typeof change!=='string'||parseBioDraft({bio:change})!==change))throw new TypeError('invalid bio');
 const active="EXISTS (SELECT 1 FROM asc_account_sessions s WHERE s.id=? AND s.account_id=? AND s.scope='web' AND s.revoked_at IS NULL AND s.expires_at>?)";
 const args=[account.session_id,account.id,now],stmts=[];
 if(change!==null)stmts.push(db.prepare(
  "INSERT INTO asc_account_profile_bio_draft(account_id,bio,updated_at) SELECT a.id,?,? FROM asc_accounts a WHERE a.id=? AND "+active+" AND (a.status='normal' OR ?='') ON CONFLICT(account_id) DO UPDATE SET bio=excluded.bio,updated_at=excluded.updated_at RETURNING account_id"
 ).bind(change,now,account.id,...args,change));
 stmts.push(db.prepare("SELECT COALESCE(b.bio,'') AS bio FROM asc_accounts a LEFT JOIN asc_account_profile_bio_draft b ON b.account_id=a.id WHERE a.id=? AND "+active).bind(account.id,...args));
 const result=await db.batch(stmts),row=result.at(-1)?.results?.[0];
 if(!row)return null;
 if(change!==null&&!result[0]?.results?.length)return {denied:true};
 return {bio:row.bio};
}
