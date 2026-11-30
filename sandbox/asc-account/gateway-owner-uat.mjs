// Live, opt-in STAGING acceptance from an authorized Node.js runtime.
import {setTimeout as wait} from 'node:timers/promises';
const gateway='https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev/api/v1/accounts/';
const website='https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/myaccount';
const token=value=>typeof value==='string'&&/^[a-f0-9]{64}$/.test(value);
const expectExpiry=process.argv.includes('--expect-expiry');
let bearer;
async function call(route,body={},authenticated=false,expectedStatus=200){
 const headers={'Content-Type':'application/json'};
 if(authenticated){
  if(!token(bearer))throw new Error('No verified Loader bearer in memory.');
  headers.Authorization='Bearer '+bearer;
 }
 if(route==='heartbeat')headers['X-ASC-Owner-Progress']='1';
 const response=await fetch(gateway+route,{
  method:'POST',headers,body:JSON.stringify(body),redirect:'error',signal:AbortSignal.timeout(10000),
 });
 if(response.headers.has('set-cookie')||!response.headers.get('content-type')?.includes('application/json'))
  throw new Error('Unexpected Gateway response.');
 const data=await response.json();
 if(expectedStatus!==200&&response.status===expectedStatus&&data.ok===false&&data.code==='session_expired')return data;
 if(!response.ok||data.ok!==true)throw new Error(route+' failed with HTTP '+response.status+'.');
 if(expectedStatus!==200)throw new Error(route+' was expected to reject this request.');
 return data;
}

async function run(){
 const pair=await call('pair/start');
 const remaining=pair.expiresAt-Math.floor(Date.now()/1000);
 if(!token(pair.secret)||!(/^[A-F0-9]{12}$/.test(pair.code))||!Number.isSafeInteger(pair.expiresAt)||remaining<=0)
  throw new Error('Unexpected pairing response.');
 process.stdout.write('Pairing expires at '+new Date(pair.expiresAt*1000).toISOString()+' ('+remaining+' seconds remaining).\n');
 if(expectExpiry){
  const initial=await call('pair/poll',{secret:pair.secret});
  if(initial.state!=='pending'||Object.hasOwn(initial,'session'))throw new Error('Unapproved pairing must stay pending.');
  process.stdout.write('PASS: unapproved pairing is pending with no session. Waiting for server expiry.\n');
  await wait(Math.max(0,pair.expiresAt*1000-Date.now())+2000);
  await call('pair/poll',{secret:pair.secret},false,410);
  process.stdout.write('PASS: the live Gateway rejected the expired pairing (HTTP 410).\n');
  return;
 }
 process.stdout.write('Open '+website+' and approve this one-time code for a disposable STAGING account.\n');
 process.stdout.write(pair.code+'\n');
 while(Date.now()/1000<pair.expiresAt){
  await wait(3000);
  const status=await call('pair/poll',{secret:pair.secret});
  if(status.state==='pending')continue;
  if(status.state!=='ready'||!token(status.session))throw new Error('Pairing authorization was not returned.');
  bearer=status.session;
  break;
 }
 if(!bearer)throw new Error('Pairing expired before approval.');
 const checked=await call('session',{},true);
 const refreshed=await call('heartbeat',{},true);
 if(typeof checked.account?.id!=='string'||checked.account.id!==refreshed.account?.id||
    !['normal','restricted_mode'].includes(refreshed.account.status)||
    !Number.isSafeInteger(refreshed.account.progress?.usageSeconds)||
    !Number.isSafeInteger(refreshed.account.progress?.streakDays)||
    !Array.isArray(refreshed.account.progress?.achievements))
  throw new Error('Verified owner profile or progress missing.');
 process.stdout.write('PASS: browser-approved pairing, authenticated HTTPS session and private owner progress.\n');
}
try {
 await run();
} catch(error){
 process.stderr.write((error instanceof Error?error.message:'Integration test failed.')+'\n');
 process.exitCode=1;
} finally {
 if(bearer){
  try{
   await call('logout',{},true);
   await call('session',{},true,401);
   process.stdout.write('PASS: temporary Loader session revoked.\n');
  } catch {
   process.stderr.write('Logout could not be confirmed. Revoke the Loader session in MyAccount.\n');
   process.exitCode=1;
  }
  bearer=undefined;
 }
}
