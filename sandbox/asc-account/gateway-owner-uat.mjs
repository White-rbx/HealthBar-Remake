// Live, opt-in STAGING acceptance from an authorized Node.js runtime.
import {setTimeout as wait} from 'node:timers/promises';
const gateway='https://arcscriptcenter-eslogin-pairing-qa.kogpasan14.workers.dev/api/v1/accounts/';
const website='https://arcscriptcenter-eslogin-edge-qa.kogpasan14.workers.dev/myaccount';
const token=value=>typeof value==='string'&&/^[a-f0-9]{64}$/.test(value);
let bearer;
async function call(route,body={},authenticated=false){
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
 if(!response.ok||data.ok!==true)throw new Error(route+' failed with HTTP '+response.status+'.');
 return data;
}

try {
 const pair=await call('pair/start');
 if(!token(pair.secret)||!(/^[A-F0-9]{12}$/.test(pair.code))||!Number.isSafeInteger(pair.expiresAt))
  throw new Error('Unexpected pairing response.');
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
} catch(error){
 process.stderr.write((error instanceof Error?error.message:'Integration test failed.')+'\n');
 process.exitCode=1;
} finally {
 if(bearer){
  try{
   await call('logout',{},true);
   process.stdout.write('PASS: temporary Loader session revoked.\n');
  } catch {
   process.stderr.write('Logout could not be confirmed. Revoke the Loader session in MyAccount.\n');
   process.exitCode=1;
  }
  bearer=undefined;
 }
}
