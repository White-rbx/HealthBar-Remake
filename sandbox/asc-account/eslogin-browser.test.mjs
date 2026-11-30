// Local Chromium plus a virtual authenticator. No request goes to an edge Worker.
import assert from 'node:assert/strict';
import {mkdtempSync,readFileSync,rmSync} from 'node:fs';
import {tmpdir} from 'node:os';
import {createRequire} from 'node:module';
import {join} from 'node:path';
import test from 'node:test';
import {fileURLToPath} from 'node:url';
import {createHash,randomBytes,randomUUID} from 'node:crypto';
import {EDGE_QA_ORIGIN as origin} from './eslogin-independent-edge-qa.mjs';

const runtime = process.env.ASC_ACCOUNT_WORKERD_PREFIX;
const root = fileURLToPath(new URL('../../',import.meta.url));
const api = '/api/v1/accounts/';

test('isolated touch UI fixture clears private sample data and cannot call a service', {
 skip: !runtime && 'requires playwright-core and Chromium', timeout: 30000,
}, async t=>{
 const require=createRequire(join(runtime,'package.json'));
 const {chromium}=require('playwright-core');
 const browser=await chromium.launch({executablePath:process.env.ASC_CHROMIUM_BIN});
 t.after(()=>browser.close());
 const page=await browser.newPage({viewport:{width:360,height:640},isMobile:true,hasTouch:true});
 let requests=0;
 await page.route('**/*',async route=>{requests++;await route.abort();});
 await page.setContent(readFileSync(new URL('./account-uat-fixture.html',import.meta.url),'utf8'));
 const tap=state=>page.locator('[data-state="'+state+'"]').tap();
 const status=()=>page.locator('#status').innerText();
 const visible=()=>page.locator('#account').isVisible();
 assert.equal(await visible(),false);
 await tap('normal');
 assert.equal(await visible(),true);
 assert.equal(await page.locator('#nickname').innerText(),'Sample QA player');
 await page.locator('#change').tap();
 assert.equal(await page.locator('#nickname').innerText(),'Sample updated player');
 assert.equal(await page.locator('#banner').innerText(),'Sample green banner');
 assert.equal(await page.locator('#avatar').innerText(),'Sample avatar B');
 await tap('restricted');
 assert.equal(await page.locator('#account-state').innerText(),'Restricted Mode');
 assert.match(await page.locator('#chat').innerText(),/locked/);
 for(const state of ['revoked','expired','deleted','cancelled']){
  await tap(state);
  assert.equal(await visible(),false);
  assert.equal(await page.locator('#nickname').textContent(),'');
  assert.equal(await page.locator('#usage').textContent(),'');
  assert.equal(await page.locator('#rejoiner').innerText(),'Rejoiner · locked');
 }
 assert.match(await status(),/previous session remains invalid/);
 assert.equal(await page.getByRole('button',{name:'MyAccount · offline',includeHidden:true}).isDisabled(),true);
 assert.equal(requests,0);
});

// These are synthetic browser profiles, not real Google Password Manager devices.
// Each case starts with an independent in-memory Worker and D1 fixture.
for(const profile of [
 {name:'Mobile Chromium',viewport:{width:393,height:852},isMobile:true,hasTouch:true},
 {name:'Desktop Chromium',viewport:{width:1280,height:900},isMobile:false,hasTouch:false},
]){
test(`isolated ESLogin ${profile.name} registers, signs in, adds a backup, pairs, and recovers`, {
 skip: !runtime && 'requires Miniflare, playwright-core and Chromium', timeout: 90000,
}, async t => {
 const require = createRequire(join(runtime,'package.json'));
 const {Miniflare,Response:LocalResponse} = require('miniflare');
 const {chromium} = require('playwright-core');
 const worker = new Miniflare({
  unsafeTriggerHandlers:true,
  modules:true,scriptPath:join(root,'sandbox/asc-account/dist/eslogin-edge-qa.mjs'),
  compatibilityDate:'2026-08-06',compatibilityFlags:['nodejs_compat'],
  d1Databases:{ACCOUNT_DB:'browser-fixture'},
  ratelimits:{ACCOUNT_RATE:{namespace_id:'20261125',simple:{limit:40,period:60}}},
  bindings:{ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',
   ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled',ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ASC_ACCOUNT_LEADERBOARD_PREVIEW:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_BIO:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_REVIEW:'isolated-qa-enabled',
   ASC_ACCOUNT_ACHIEVEMENT_ACTIVITY:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_MODERATION:'isolated-qa-enabled',
   ASC_ACCOUNT_SHARED_PROFILES:'isolated-qa-enabled',ASC_ACCOUNT_SECURITY:'isolated-qa-enabled',
   ASC_ACCOUNT_TRUSTED_DEVICES:'isolated-qa-enabled',
   ASC_ACCOUNT_LEGACY:'isolated-qa-enabled',ASC_LEGACY_CUTOFF_UTC:'1795000000',
   ASC_ACCOUNT_DELETION_CRON:'isolated-qa-enabled',ACCOUNT_TOTP_KEY:'ab'.repeat(32),
   ACCOUNT_TURNSTILE_SECRET:'fixture',ACCOUNT_TURNSTILE_SITE_KEY:'fixture_site'},
  outboundService:async request=>{
   if(new URL(request.url).origin==='https://thumbnails.roblox.com'){
    return LocalResponse.json({data:[{targetId:123,state:'Completed',imageUrl:'https://t0.rbxcdn.com/qa-fixture'}]});
   }
   assert.equal(request.url,'https://challenges.cloudflare.com/turnstile/v0/siteverify');
   const {response,secret}=await request.json();
   return LocalResponse.json({success:secret==='fixture'&&['asc_register','asc_recover'].includes(response),
    hostname:new URL(origin).hostname,action:response});
  },
 });
 t.after(()=>worker.dispose());
 const db=await worker.getD1Database('ACCOUNT_DB');
 for(const name of ['asc_unified_account','asc_passkey','asc_passkey_recovery','asc_passkey_backup','asc_passkey_account_actions','asc_achievements','asc_achievement_activity','asc_leaderboard_visibility','asc_profile_bio_draft']){
  const sql=readFileSync(join(root,'migrations',name+'_ISOLATED_QA_ONLY.sql'),'utf8');
  await db.batch(sql.replace(/^--.*$/gm,'').split(';').map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 }
 const reviewSQL=readFileSync(join(root,'migrations','asc_profile_review_ISOLATED_QA_ONLY.sql'),'utf8');
 await db.batch(reviewSQL.split('-- asc-statement').map(x=>x.replace(/^--.*$/gm,'').trim()).filter(Boolean).map(x=>db.prepare(x)));
 for(const name of ['asc_profile_review_actions','asc_shared_profiles']){
  const sql=readFileSync(join(root,'migrations',name+'_ISOLATED_QA_ONLY.sql'),'utf8');
  await db.batch(sql.replace(/^--.*$/gm,'').split(';').map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 }
 const securitySQL=readFileSync(join(root,'migrations','asc_account_security_ISOLATED_QA_ONLY.sql'),'utf8');
 const [securityTables,...securityTriggers]=securitySQL.split('-- asc-statement');
 await db.batch([...securityTables.split(';'),...securityTriggers].map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 const trustSQL=readFileSync(join(root,'migrations','asc_trusted_devices_ISOLATED_QA_ONLY.sql'),'utf8');
 const [trustTables,...trustTriggers]=trustSQL.split('-- asc-statement');
 await db.batch([...trustTables.split(';'),...trustTriggers].map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 const legacySQL=readFileSync(join(root,'migrations','asc_legacy_account_ISOLATED_QA_ONLY.sql'),'utf8');
 const [legacyTables,...legacyTriggers]=legacySQL.split('-- asc-statement');
 await db.batch([...legacyTables.split(';'),...legacyTriggers].map(s=>s.trim()).filter(Boolean).map(s=>db.prepare(s)));
 const browser=await chromium.launch({executablePath:process.env.ASC_CHROMIUM_BIN});
 t.after(()=>browser.close());
 const context=await browser.newContext({viewport:profile.viewport,isMobile:profile.isMobile,hasTouch:profile.hasTouch,serviceWorkers:'block'});
 const page=await context.newPage();
 page.setDefaultTimeout(9000);
 const cdp=await context.newCDPSession(page);
 await cdp.send('WebAuthn.enable');
 async function authenticator(){
  const {authenticatorId}=await cdp.send('WebAuthn.addVirtualAuthenticator',{options:{
   protocol:'ctap2',transport:'usb',hasResidentKey:true,hasUserVerification:true,
   automaticPresenceSimulation:true,isUserVerified:true,
  }});
  return authenticatorId;
 }
 let device=await authenticator();
 async function replaceDevice(){
  await cdp.send('WebAuthn.removeVirtualAuthenticator',{authenticatorId:device});
  device=await authenticator();
 }
 const fixtureRoute=async route=>{
  const req=route.request(),url=new URL(req.url());
  // Serve a tiny synthetic PNG locally, never contact Roblox CDN in QA.
  if(url.href==='https://t0.rbxcdn.com/qa-fixture')return route.fulfill({
   status:200,contentType:'image/png',
   body:Buffer.from('iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+jP1sAAAAASUVORK5CYII=','base64'),
  });
  if(url.origin!==origin)return route.abort();
  const headers=await req.allHeaders();
  const response=await worker.dispatchFetch(url.href,{method:req.method(),headers,body:req.postData()??undefined});
  const h=Object.fromEntries(response.headers);
  if(response.headers.has('set-cookie'))h['set-cookie']=response.headers.getSetCookie().join('\n');
  if(url.pathname===api+'passkey/backup/verify-current'&&response.ok)await replaceDevice();
  // Playwright relays Chromium's own Origin and cookie headers without overriding them.
  await route.fulfill({status:response.status,headers:h,body:Buffer.from(await response.arrayBuffer())});
 };
 await context.route('**/*',fixtureRoute);
 async function submit(form,action){
  // Fixture replaces only Turnstile output in the disconnected local browser.
  await form.evaluate((form,action)=>{
   const field=document.createElement('input');
   field.type='hidden';field.name='cf-turnstile-response';field.value=action;form.append(field);
  },action);
  await form.locator('[name=presence]').check();
  await form.locator('[type=submit]').click();
 }
 const status=fragment=>page.locator('#status').filter({hasText:fragment}).waitFor();
 const select=async view=>page.locator('#account-sections [data-account-view="'+view+'"]').click();
 const expand=title=>page.getByText(title,{exact:true}).evaluate(node=>{node.parentElement.open=true;});
 const loader=(op,body={},session)=>worker.dispatchFetch(origin+api+op,{
  method:'POST',headers:{'Content-Type':'application/json',...(session?{Authorization:'Bearer '+session}:{})},
  body:JSON.stringify(body),
 });
 async function pair(){
  await select('all');
  const begin=await loader('pair/start');assert.equal(begin.status,200);
  const {code,secret}=await begin.json();
  const form=page.locator('#pair-form');
  await form.locator('[name=code]').evaluate((field,value)=>{field.value=value;},code);
  await form.locator('[name=confirm]').check();
  await form.locator('button').click();
  await status('Pairing approved');
  const response=await loader('pair/poll',{secret,remember:true});
  assert.equal(response.status,200);
  const result=await response.json();
  assert.equal(result.state,'ready');
  assert.equal((await loader('pair/poll',{secret,remember:true})).status,410);
  return result.session;
 }
 await page.goto(origin+'/login');
 await page.locator('#open-signin').click();
 await page.locator('#tab-register').click();
 const reg=page.locator('#register-form');
 await reg.locator('[name=username]').fill('SyntheticBrowser');
 await submit(reg,'asc_register');
 await status('Passkey registered');
 const codes=(await page.locator('#recovery-code-list').textContent()).trim().split('\n');
 assert.equal(codes.length,8);
 await page.locator('#sign-out').click();
 await status('Signed out');
 await page.locator('#open-signin').click();
 assert.equal(await page.locator('#remember-browser').isChecked(),false);
 await page.locator('#passkey-login').click();
 await status('Signed in using a passkey');
 assert.equal((await context.cookies()).some(c=>c.name==='__Host-ascqa-device'),false);
 // Section navigation keeps the existing forms and authorization state.
 const views=page.locator('#account-sections');
 assert.equal(await views.locator('[data-account-view="admin"]').isVisible(),false);
 assert.equal(await views.locator('[data-account-view="overview"]').getAttribute('aria-pressed'),'true');
 assert.equal(await page.locator('#recovery-codes').isVisible(),false);
 if(profile.isMobile){
  for(const [width,height] of [[320,720],[360,780],[390,844],[430,932],[740,360],[1280,900]]){
   await page.setViewportSize({width,height});
   for(const view of ['profile','sharing','pairing','security','all','overview']){
    await select(view);
    assert.equal(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),true,width+' '+view);
   }
   if(process.env.ASC_QA_SCREENSHOTS&&[320,390,430,740].includes(width)){
    await page.screenshot({path:join(process.env.ASC_QA_SCREENSHOTS,'MyAccount-Overview-'+width+'.png'),animations:'disabled'});
   }
  }
  await page.setViewportSize(profile.viewport);
 }
 await views.locator('[data-account-view="profile"]').click();
 assert.equal(await views.locator('[data-account-view="profile"]').getAttribute('aria-pressed'),'true');
 assert.equal(await page.locator('#profile-form').isVisible(),true);
 assert.equal(await page.locator('#pair-form').isVisible(),false);
 await views.locator('[data-account-view="pairing"]').click();
 assert.equal(await page.locator('#pair-form').isVisible(),true);
 assert.equal(await page.locator('#profile-form').isVisible(),false);
 await views.locator('[data-account-view="all"]').click();
 assert.equal(await page.locator('#pair-form').isVisible(),true);
 assert.equal(await page.locator('#moderator').isVisible(),false);
 await expand('Security & Privacy');
 await expand('Manage Passkeys');
 const securityHeader=page.locator('#security-privacy > summary');
 const passkeyHeader=page.locator('#security-privacy details > summary').filter({hasText:'Manage Passkeys'});
 assert.equal(await securityHeader.locator('svg[data-lucide="shield-check"]').count(),1);
 assert.equal(await passkeyHeader.locator('svg[data-lucide="key-round"]').count(),1);
 assert.notEqual(await securityHeader.evaluate(el=>getComputedStyle(el).backgroundColor),await passkeyHeader.evaluate(el=>getComputedStyle(el).backgroundColor));
 const passkeyOpenColor=await passkeyHeader.evaluate(el=>getComputedStyle(el).backgroundColor);
 await passkeyHeader.click();
 assert.notEqual(await passkeyHeader.evaluate(el=>getComputedStyle(el).backgroundColor),passkeyOpenColor);
 await passkeyHeader.click();
 await page.locator('#add-backup-passkey').click();
 await status('Backup passkey added');
 await page.locator('#sign-out').click();
 await status('Signed out');
 await page.locator('#open-signin').click();
 async function remember(){
  await page.locator('#remember-browser').check();
  await page.locator('#passkey-login').click();
  await status('This browser is remembered.');
  await select('all');
  const cookie=(await context.cookies()).find(c=>c.name==='__Host-ascqa-device');
  assert.equal(cookie.httpOnly,true);
  assert.equal(cookie.secure,true);
  assert.equal(cookie.sameSite,'Strict');
  return cookie;
 }
 const original=await remember();
 await expand('Security & Privacy');
 await expand('Trusted Devices');
 await page.locator('#load-trusted-devices').click();
 const list=page.locator('#trusted-devices');
 await list.getByText(/this browser/).waitFor();
 assert.match(await list.innerText(),/Device ID ••••[a-f0-9]{6}/);
 await list.getByLabel('Device name').fill('QA browser');
 await list.getByRole('button',{name:'Rename Device',exact:true}).click();
 await status('Trusted browser renamed.');
 assert.match(await list.innerText(),/QA browser/);
 const row=await db.prepare('SELECT id, session_id, secret_digest FROM asc_account_trusted_devices').first();
 assert.equal(row.secret_digest,createHash('sha256').update(original.value).digest('hex'));
 await db.prepare('UPDATE asc_account_sessions SET expires_at=0 WHERE id=?').bind(row.session_id).run();
 await page.goto(origin+'/signin');
 await page.locator('#restore-browser').click();
 await status('Website session restored.');
 await select('all');
 const rotated=(await context.cookies()).find(c=>c.name==='__Host-ascqa-device');
 assert.notEqual(rotated.value,original.value);
 assert.equal(rotated.value.split('.')[0],row.id);
 const old=await worker.dispatchFetch(origin+api+'trusted-browser/restore',{
  method:'POST',headers:{Origin:origin,'Content-Type':'application/json',Cookie:original.name+'='+original.value},body:'{}',
 });
 assert.equal(old.status,401);
 const pending=await (await loader('pair/start')).json();
 const form=page.locator('#pair-form');
 await form.locator('[name=code]').fill(pending.code);
 await form.locator('[name=confirm]').check();
 await form.locator('button').click();
 await status('verify with your passkey before approving');
 assert.equal((await (await loader('pair/poll',{secret:pending.secret})).json()).state,'pending');
 await page.locator('#tab-login').click();
 const renewed=await remember();
 assert.equal(renewed.value.split('.')[0],row.id);
 assert.equal((await db.prepare('SELECT COUNT(*) AS n FROM asc_account_trusted_devices').first()).n,1);
 await expand('Security & Privacy');
 await expand('Trusted Devices');
 await page.locator('#load-trusted-devices').click();
 await list.getByText(/this browser/).waitFor();
 await page.locator('#forget-browser').click();
 await status('Browser trust revoked.');
 assert.equal((await context.cookies()).some(c=>c.name==='__Host-ascqa-device'),false);
 await select('profile');
 await page.locator('#profile-nickname').fill('Browser QA');
 await page.locator('#profile-image').fill('123');
 await page.locator('#profile-banner-id').fill('123');
 await page.getByRole('button',{name:'Preview images'}).click();
 await status('Image preview. Save profile to apply.');
 assert.equal(await page.locator('#avatar-image').getAttribute('src'),'https://t0.rbxcdn.com/qa-fixture');
 assert.equal(await page.locator('#banner-image').getAttribute('src'),'https://t0.rbxcdn.com/qa-fixture');
 assert.equal((await db.prepare("SELECT profile_image FROM asc_accounts WHERE username='syntheticbrowser'").first()).profile_image,null);
 await page.getByRole('button',{name:'Save profile'}).click();
 await status('Profile saved');
 assert.equal(await page.locator('#identity').textContent(),'Browser QA (@syntheticbrowser)');
 assert.match(await page.locator('#arc-id').textContent(),/^ArcID [0-9a-f-]{36}$/);
 assert.equal(await page.locator('#avatar-image').getAttribute('src'),'https://t0.rbxcdn.com/qa-fixture');
 assert.equal(await page.locator('#violation-history').isVisible(),false);
 assert.equal(await page.locator('#moderator').isVisible(),false);
 await select('all');
 await page.getByText('Feedback and case history',{exact:true}).click();
 await page.locator('#feedback-topic').fill('Synthetic feedback');
 await page.locator('#feedback-description').fill('Synthetic account feedback long enough for the approved submission form.');
 await page.locator('#send-feedback').click();
 await status('Feedback submitted for review');
 assert.equal((await db.prepare("SELECT COUNT(*) AS n FROM asc_account_achievements WHERE achievement_id='feedback_first_sent'").first()).n,1);
 await page.locator('#account-achievements summary').click();
 await page.locator('#load-achievements').click();
 await status('Achievements refreshed');
 const awards=page.locator('#achievement-list details');
 assert.equal(await awards.count(),15);
 const firstFeedbackAward=awards.filter({has:page.getByText('First sent',{exact:true})});
 const hunter=awards.filter({has:page.getByText('Bug Hunter / Supporter',{exact:true})});
 assert.equal(await firstFeedbackAward.getAttribute('data-achievement-state'),'earned');
 assert.equal(await hunter.getAttribute('data-achievement-state'),'not-earned');
 assert.equal(await firstFeedbackAward.locator('summary [data-lucide="circle-check"]').count(),1);
 assert.equal(await firstFeedbackAward.locator('summary [data-lucide="message-square"]').count(),1);
 assert.equal(await hunter.locator('summary [data-lucide="circle"]').count(),1);
 assert.equal(await firstFeedbackAward.locator('summary .achievement-sr-only').textContent(),'Earned');
 assert.equal(await firstFeedbackAward.locator('summary svg[aria-hidden="true"]').count(),2);
 await firstFeedbackAward.locator('summary').click();
 assert.equal(await firstFeedbackAward.getByText('Submit your first Feedback',{exact:true}).isVisible(),true);
 await firstFeedbackAward.locator('summary').click();
 const trackActivity=page.locator('#achievement-activity-opt-in');
 assert.equal(await trackActivity.isChecked(),false);
 await trackActivity.check();
 await page.locator('#save-achievement-activity').click();
 await status('Activity setting saved');
 assert.equal(await trackActivity.isChecked(),true);
 await trackActivity.uncheck();
 await page.locator('#save-achievement-activity').click();
 await status('Activity setting saved');
 assert.equal(await trackActivity.isChecked(),false);
 await expand('Leaderboard visibility draft');
 await page.locator('#load-leaderboard-visibility').click();
 await status('Visibility draft refreshed');
 assert.match(await page.locator('#leaderboard-card-preview').textContent(),/Private profile/);
 await page.locator('#leaderboard-listed').check();
 await page.locator('#leaderboard-badges').check();
 await page.locator('#save-leaderboard-visibility').click();
 await status('Visibility draft saved');
 assert.match(await page.locator('#leaderboard-card-preview').textContent(),/First sent/);
 assert.equal(await page.locator('.compact-banner img').getAttribute('src'),'https://t0.rbxcdn.com/qa-fixture');
 assert.equal(await page.locator('.compact-avatar img').getAttribute('src'),'https://t0.rbxcdn.com/qa-fixture');
 assert.equal(await page.locator('.compact-name').textContent(),'Browser QA');
 await page.locator('.compact-badges summary').click();
 assert.match(await page.locator('.compact-badges').textContent(),/Feedback · First sent/);
 await page.locator('#leaderboard-badges').uncheck();
 await page.locator('#save-leaderboard-visibility').click();
 await status('Visibility draft saved');
 assert.equal(await page.locator('.compact-profile-card img').count(),2);
 assert.equal(await page.locator('.compact-badges').count(),0);
 await page.locator('#profile-bio-section summary').click();
 await page.locator('#profile-bio').fill('I enjoy making games.');
 await page.locator('#save-profile-bio').click();
 await status('Bio draft saved');
 await page.locator('#load-leaderboard-visibility').click();
 await status('Visibility draft refreshed');
 await page.getByRole('button',{name:'View Profile',exact:true}).click();
 await page.locator('.full-profile-details').filter({hasText:'I enjoy making games.'}).waitFor();
 await page.getByRole('button',{name:'Close Profile',exact:true}).click();
 assert.equal(await page.locator('.full-profile-details').isVisible(),false);
 const anonymousBio=await worker.dispatchFetch(origin+api+'profile/bio',{method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}'});
 assert.equal(anonymousBio.status,401);
 await page.locator('#profile-review-section summary').click();
 await page.locator('#profile-review-refresh').click();
 await status('Profile review refreshed');
 assert.match(await page.locator('#profile-review-status').textContent(),/Not submitted/);
 await page.locator('#profile-review-consent').check();
 await page.locator('#profile-review-submit').click();
 await status('Profile review requested');
 assert.match(await page.locator('#profile-review-status').textContent(),/Pending review/);
 await page.locator('#profile-review-withdraw').click();
 await status('Profile review withdrawn');
 assert.match(await page.locator('#profile-review-status').textContent(),/Not submitted/);
 await page.locator('#profile-review-consent').check();
 await page.locator('#profile-review-submit').click();
 await status('Profile review requested');
 const anonymousReview=await worker.dispatchFetch(origin+api+'profile/review',{method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}'});
 assert.equal(anonymousReview.status,401);
 const readerId=randomUUID(),readerToken=randomBytes(32).toString('hex'),now=Math.floor(Date.now()/1000);
 const readerDigest=createHash('sha256').update(readerToken).digest('hex');
 await db.prepare("INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,'qa_other','unused','QA Other',?)").bind(readerId,now).run();
 await db.prepare("INSERT INTO asc_account_sessions(id,account_id,digest,scope,created_at,expires_at) VALUES(?,?,?,'web',?,?)").bind(randomUUID(),readerId,readerDigest,now,now+600).run();
 const reader=(route,body={},cookie=true)=>worker.dispatchFetch(origin+api+route,{
  method:'POST',headers:{Origin:origin,'Content-Type':'application/json',...(cookie?{Cookie:'__Host-ascqa='+readerToken}:{})},body:JSON.stringify(body),
 });
 const roster=async()=>{const response=await reader('leaderboard/account/list');assert.equal(response.status,200);return (await response.json()).profiles;};
 assert.equal((await reader('leaderboard/account/list',{},false)).status,401);
 assert.equal((await reader('moderation/profile-queue')).status,403);
 assert.deepEqual(await roster(),[]);
 // The fixture selects an approved revision to exercise the reader and owner UI.
 // Moderator authorization and changes between review and decision have separate D1 coverage.
 await db.prepare("UPDATE asc_account_profile_review SET decision='approved' WHERE decision='pending'").run();
 assert.deepEqual(await roster(),[]);
 await page.locator('#account-leaderboard summary').click();
 await page.locator('#account-leaderboard-refresh').click();
 await page.locator('#account-sharing-status').filter({hasText:'You can share it now'}).waitFor();
 if(profile.isMobile&&process.env.ASC_QA_SCREENSHOTS){
  await select('sharing');
  await page.locator('#profile-review-refresh').click();
  await page.locator('#profile-review-status').filter({hasText:'Approved. Open Account Leaderboard'}).waitFor();
  await page.locator('#profile-review-section').scrollIntoViewIfNeeded();
  await page.screenshot({path:join(process.env.ASC_QA_SCREENSHOTS,'MyAccount-Profile-Review-390.png'),animations:'disabled'});
  await select('all');
 }
 await page.locator('#account-sharing-consent').check();
 await page.getByRole('button',{name:'Share approved profile',exact:true}).click();
 await page.locator('#account-sharing-status').filter({hasText:'Your approved profile is shared'}).waitFor();
 const [profileCard]=await roster();
 assert.equal(profileCard.nickname,'Browser QA');
 assert.equal(profileCard.bio,undefined);
 assert.deepEqual(profileCard.achievements,[]);
 assert.deepEqual(Object.keys(profileCard).sort(),['achievements','bannerColor','bannerThumbnail','canReport','imageThumbnail','nickname','profileKey']);
 const view=await reader('leaderboard/account/profile',{profileKey:profileCard.profileKey});
 assert.match(view.headers.get('Cache-Control'),/no-store/);
 assert.equal((await view.json()).profile.bio,'I enjoy making games.');
 const shareCard=page.locator('#account-leaderboard-list .compact-profile-card');
 await shareCard.getByRole('button',{name:'View Profile',exact:true}).click();
 await shareCard.locator('.full-profile-details').filter({hasText:'I enjoy making games.'}).waitFor();
 assert.equal(await shareCard.getByRole('button',{name:'Report Profile'}).count(),0);
 const report={profileKey:profileCard.profileKey,reason:'other'};
 const reportAttempts=await Promise.all([reader('leaderboard/account/report',report),reader('leaderboard/account/report',report)]);
 assert.deepEqual(reportAttempts.map(x=>x.status).sort(),[200,409]);
 assert.deepEqual(await roster(),[]);
 assert.equal((await reader('leaderboard/account/profile',{profileKey:profileCard.profileKey})).status,404);
 assert.doesNotMatch(await page.locator('#leaderboard-card-preview').textContent(),/ArcID|syntheticbrowser/);
 await page.locator('#leaderboard-listed').uncheck();
 await page.locator('#save-leaderboard-visibility').click();
 await status('Visibility draft saved');
 assert.match(await page.locator('#leaderboard-card-preview').textContent(),/Private profile/);
 assert.equal(await page.locator('#leaderboard-badges').isChecked(),false);
 await page.locator('#profile-review-refresh').click();
 await status('Profile review refreshed');
 assert.match(await page.locator('#profile-review-status').textContent(),/Save Join Leaderboard/);
 assert.equal((await db.prepare('SELECT COUNT(*) AS n FROM asc_account_profile_shares').first()).n,0);
 await db.batch([
  db.prepare('DELETE FROM asc_account_sessions WHERE account_id=?').bind(readerId),
  db.prepare('DELETE FROM asc_accounts WHERE id=?').bind(readerId),
 ]);
 const anonymousAwards=await worker.dispatchFetch(origin+api+'achievements',{
  method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}',
 });
 assert.equal(anonymousAwards.status,401);
 const loaderAwards=await worker.dispatchFetch(origin+api+'achievements',{
  method:'POST',headers:{'Content-Type':'application/json'},body:'{}',
 });
 assert.equal(loaderAwards.status,404);
 await page.locator('#feedback-history').getByRole('button',{name:'Edit'}).click();
 await page.locator('#feedback-topic').fill('Updated synthetic feedback');
 await page.locator('#send-feedback').click();
 await status('Feedback updated');
 assert.match(await page.locator('#feedback-history').textContent(),/Updated synthetic feedback/);
 await page.locator('#feedback-history').getByRole('button',{name:'Remove'}).click();
 await status('Feedback removed');
 assert.equal(await page.locator('#feedback-history').getByRole('button',{name:'Edit'}).count(),0);
 const accountId=(await db.prepare('SELECT id FROM asc_accounts WHERE username=?').bind('syntheticbrowser').first()).id;
 await page.locator('#legacy-migration summary').click();
 await page.locator('#legacy-status').filter({hasText:'Migration unavailable'}).waitFor();
 assert.equal(await page.locator('#legacy-link').isDisabled(),true);
 // Establish a synthetic verified link through the isolated fixture only.
 await db.prepare("INSERT INTO asc_account_verified_links VALUES('roblox_oidc','12345',?,1794999900)").bind(accountId).run();
 await db.prepare('INSERT INTO asc_account_legacy_snapshots VALUES(?,?,?,?,?,?,?)')
  .bind('12345','1'.repeat(64),1795000000,1794999800,'browser-fixture',1,
   JSON.stringify({participation:'historical_leaderboard',status:'normal',usageSeconds:90,days:[],awards:[],cases:[]})).run();
 await page.locator('#legacy-refresh').click();
 await page.locator('#legacy-status').filter({hasText:'Ready to migrate'}).waitFor();
 await page.locator('#legacy-confirm').click();
 await page.locator('#legacy-status').filter({hasText:'Migration completed'}).waitFor();
 assert.equal((await db.prepare('SELECT usage_after FROM asc_account_legacy_migrations WHERE account_id=?').bind(accountId).first()).usage_after,90);
 await page.locator('#load-achievements').click();
 await status('Achievements refreshed');
 const legacyAwardRow=page.locator('#achievement-list details').filter({has:page.getByText('Legacy Account',{exact:true})});
 assert.equal(await legacyAwardRow.getAttribute('data-achievement-state'),'earned');
 assert.equal(await legacyAwardRow.locator('summary [data-lucide="award"]').count(),1);
 await page.locator('#legacy-refresh').click();
 await page.locator('#legacy-status').filter({hasText:'Already migrated'}).waitFor();
 assert.equal(await page.locator('#legacy-confirm').isDisabled(),true);
 await db.prepare("INSERT INTO asc_account_cases(id,account_id,kind,reason,created_at) VALUES(?,?,'violation',?,?)")
  .bind(crypto.randomUUID(),accountId,'Synthetic moderation case',1800000000).run();
 await page.locator('#load-cases').click();
 await status('Cases refreshed');
 await page.locator('#violation-history summary').click();
 await page.locator('#violations textarea').fill('Synthetic appeal asking the moderator to review this account violation.');
 await page.locator('#violations').getByRole('button',{name:'Submit appeal'}).click();
 await status('Appeal submitted for review');
 assert.equal(await page.locator('#violations').getByRole('button',{name:'Submit appeal'}).count(),0);

 const browserRevoked=await pair();
 await expand('Security & Privacy');
 await expand('Active Sessions');
 await page.locator('#load-sessions').click();
 await status('Sessions refreshed');
 await page.getByRole('button',{name:'Revoke session'}).click();
 await status('Session revoked');
 assert.equal((await loader('session',{},browserRevoked)).status,401);
 const first=await pair();
 assert.equal((await (await loader('session',{},first)).json()).account.status,'normal');
 await db.prepare("UPDATE asc_accounts SET status='restricted_mode' WHERE username=?").bind('syntheticbrowser').run();
 assert.equal((await (await loader('session',{},first)).json()).account.status,'restricted_mode');
 await db.prepare("UPDATE asc_account_sessions SET expires_at=0 WHERE scope='loader'").run();
 assert.equal((await loader('session',{},first)).status,401);
 const second=await pair();
 assert.equal((await loader('logout',{},second)).status,200);
 assert.equal((await loader('session',{},second)).status,401);
 const third=await pair();
 await page.locator('#sign-out').click();
 await status('Signed out');
 await page.locator('#open-signin').click();
 await page.locator('#tab-recovery').click();
 const recover=page.locator('#recovery-form');
 await recover.locator('[name=username]').fill('SyntheticBrowser');
 await recover.locator('[name=code]').evaluate((field,value)=>{field.value=value;},codes[0]);
 await replaceDevice();
 await submit(recover,'asc_recover');
 await status('Account recovered');
 await select('all');
 assert.equal((await loader('session',{},third)).status,401);
 assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_account_passkeys').first()).n,1);
 const challenge=await worker.dispatchFetch(origin+api+'passkey/login/options',{
  method:'POST',headers:{Origin:origin,'Content-Type':'application/json'},body:'{}',
 });
 assert.equal(challenge.status,200);
 const challengeCookie=challenge.headers.getSetCookie()[0].split(';',1)[0];
 await db.prepare('UPDATE asc_account_passkey_flows SET created_at=1, expires_at=2').run();
 const expired=await worker.dispatchFetch(origin+api+'passkey/login/verify',{
  method:'POST',headers:{Origin:origin,Cookie:challengeCookie,'Content-Type':'application/json'},
  body:JSON.stringify({response:{id:'expired-local-fixture'}}),
 });
 assert.equal(expired.status,410);
 const newCodes=(await page.locator('#recovery-code-list').textContent()).trim().split('\n');
 assert.equal(newCodes.length,8);
 assert.ok(!newCodes.some(code=>codes.includes(code)));
 await expand('Security & Privacy');
 await expand('Manage Passkeys');
 await page.locator('#load-passkeys').click();
 await status('Passkeys refreshed');
 assert.equal(await page.getByRole('button',{name:'Remove passkey',exact:true}).count(),0);
 await page.getByLabel('Passkey label').fill('QA phone');
 await page.getByRole('button',{name:'Rename passkey',exact:true}).click();
 await status('Passkey renamed');
 assert.match(await page.locator('#registered-passkeys').innerText(),/QA phone/);
 await expand('Recovery Codes');
 await page.locator('#rotate-recovery').click();
 await status('New recovery codes generated');
 const regenerated=(await page.locator('#recovery-code-list').textContent()).trim().split('\n');
 assert.equal(regenerated.length,8);
 assert.ok(regenerated.every(code=>!newCodes.includes(code)));
 const activeRecovery=await db.prepare('SELECT code_digest FROM asc_account_passkey_recovery_codes WHERE account_id=?').bind(accountId).all();
 assert.equal(activeRecovery.results.length,8);
 assert.ok(activeRecovery.results.every(({code_digest})=>regenerated.some(code=>createHash('sha256').update(code).digest('hex')===code_digest)));
 const liveLoader=await pair();
 await expand('Active Sessions');
 await page.locator('#sign-out-all').click();
 await status('Signed out of all devices');
 assert.equal((await loader('session',{},liveLoader)).status,401);
 async function signInAgain(){
  await page.locator('#passkey-login').click();
  await status('Signed in using a passkey');
 }
 await page.locator('#open-signin').click();
 await signInAgain();
 assert.equal(await page.locator('#recovery-codes').isVisible(),false);
 const deletionLoader=await pair();
 await expand('Security & Privacy');
 await expand('Danger Zone');
 await page.getByLabel('Type DELETE to confirm').fill('DELETE');
 await page.getByRole('button',{name:'Delete Account',exact:true}).click();
 await status('Account scheduled for deletion');
 assert.equal((await loader('session',{},deletionLoader)).status,401);
 assert.equal((await db.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes').first()).n,0);
 const crossOrigin=await worker.dispatchFetch(origin+api+'passkey/security/cancel',{
  method:'POST',headers:{Origin:'https://example.invalid','Content-Type':'application/json'},body:'{}',
 });
 assert.equal(crossOrigin.status,404);
 await page.locator('#open-signin').click();
 await page.locator('#passkey-login').click();
 await page.getByRole('heading',{name:'Account scheduled for deletion'}).waitFor();
 assert.match(await page.locator('#deletion-days').textContent(),/30 days remaining/);
 assert.equal(await page.locator('#account').isVisible(),false);
 await page.getByRole('button',{name:'Cancel Account Deletion',exact:true}).click();
 await status('Deletion cancelled');
 await signInAgain();
 assert.equal((await loader('session',{},deletionLoader)).status,401);
 assert.equal((await db.prepare('SELECT status FROM asc_accounts WHERE id=?').bind(accountId).first()).status,'restricted_mode');
 assert.equal((await db.prepare('SELECT COUNT(*) AS n FROM asc_account_passkey_recovery_codes').first()).n,0);
 // Synthetic cross-context reuse of one resident credential, not Google sync.
 // Only locally generated virtual credentials are copied; never print or persist them.
 if(profile.isMobile){
  const before=await db.prepare('SELECT id FROM asc_accounts').first();
  const virtual=await cdp.send('WebAuthn.getCredentials',{authenticatorId:device});
  assert.equal(virtual.credentials.length,1);
  await page.locator('#sign-out').click();
  await status('Signed out');
  const desktop=await browser.newContext({viewport:{width:1280,height:900},serviceWorkers:'block'});
  try{
   await desktop.route('**/*',fixtureRoute);
   const other=await desktop.newPage();
   other.setDefaultTimeout(9000);
   const otherCDP=await desktop.newCDPSession(other);
   await otherCDP.send('WebAuthn.enable');
   const {authenticatorId}=await otherCDP.send('WebAuthn.addVirtualAuthenticator',{options:{
    protocol:'ctap2',transport:'usb',hasResidentKey:true,hasUserVerification:true,
    automaticPresenceSimulation:true,isUserVerified:true,
   }});
   // Transfer the test-only resident key in memory to simulate availability on
   // another device. This does not exercise a real password-manager sync service.
   await otherCDP.send('WebAuthn.addCredential',{authenticatorId,credential:virtual.credentials[0]});
   await other.goto(origin+'/login');
   await other.locator('#open-signin').click();
   await other.locator('#passkey-login').click();
   await other.locator('#status').filter({hasText:'Signed in using a passkey'}).waitFor();
   assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_accounts').first()).n,1);
   assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_account_passkeys').first()).n,1);
   assert.equal((await db.prepare('SELECT id FROM asc_accounts').first()).id,before.id);
   const active=await db.prepare("SELECT account_id FROM asc_account_sessions WHERE scope='web' AND revoked_at IS NULL AND expires_at>?").bind(Math.floor(Date.now()/1000)).first();
   assert.equal(active?.account_id,before.id);
   await other.locator('#sign-out').click();
   await other.locator('#status').filter({hasText:'Signed out'}).waitFor();
  } finally {await desktop.close();}
 }
 const cutoff=Math.floor(Date.now()/1000)-1,grace=30*86400;
 await db.prepare('INSERT INTO asc_account_deletions VALUES(?,?,?)').bind(accountId,cutoff-grace,cutoff).run();
 const scheduled=new URL('/cdn-cgi/handler/scheduled',origin);
 scheduled.searchParams.set('cron','15 * * * *');
 assert.equal((await worker.dispatchFetch(scheduled.href)).status,200);
 assert.ok(await db.prepare('SELECT id FROM asc_accounts WHERE id=?').bind(accountId).first());
 scheduled.searchParams.set('cron','*/15 * * * *');
 const cleanup=await worker.dispatchFetch(scheduled.href);
 assert.equal(cleanup.status,200,await cleanup.text());
 assert.equal(await db.prepare('SELECT id FROM asc_accounts WHERE id=?').bind(accountId).first(),null);
 assert.equal((await db.prepare('PRAGMA foreign_key_check').all()).results.length,0);

});
}

test('protected Verified Account and Profile Moderation stay separate at 320 px', {
 skip: !runtime && 'requires Miniflare, playwright-core and Chromium', timeout: 90000,
}, async t=>{
 const require=createRequire(join(runtime,'package.json'));
 const {Miniflare,Response:LocalResponse}=require('miniflare');
 const {chromium}=require('playwright-core');
 const persistence=mkdtempSync(join(tmpdir(),'asc-verification-mobile-'));
 const acceptedTokens=new Set();
 const options={
  modules:true,scriptPath:join(root,'sandbox/asc-account/dist/eslogin-edge-qa.mjs'),
  compatibilityDate:'2026-08-06',compatibilityFlags:['nodejs_compat'],
  d1Databases:{ACCOUNT_DB:'protected-verification-browser'},d1Persist:persistence,
  ratelimits:{ACCOUNT_RATE:{namespace_id:'32119',simple:{limit:40,period:60}}},
  bindings:{ASC_ACCOUNT_MODE:'isolated-qa',ASC_ACCOUNT_AUTH_MODE:'passkey',
   ASC_ACCOUNT_LAUNCH_STATE:'isolated-test-enabled',ASC_ACCOUNT_SECURITY:'isolated-qa-enabled',
   ASC_ACCOUNT_ACHIEVEMENTS:'isolated-qa-enabled',ASC_ACCOUNT_LEADERBOARD_PREVIEW:'isolated-qa-enabled',
   ASC_ACCOUNT_PROFILE_BIO:'isolated-qa-enabled',ASC_ACCOUNT_PROFILE_REVIEW:'isolated-qa-enabled',
   ASC_ACCOUNT_PROFILE_MODERATION:'isolated-qa-enabled',ASC_ACCOUNT_SHARED_PROFILES:'isolated-qa-enabled',
   ACCOUNT_TOTP_KEY:'bc'.repeat(32),ACCOUNT_TURNSTILE_SECRET:'synthetic',ACCOUNT_TURNSTILE_SITE_KEY:'fixture_site'},
  outboundService:async request=>{
   if(request.url==='https://users.roblox.com/v1/users'){
    assert.deepEqual((await request.json()).userIds,[12345]);
    return LocalResponse.json({data:[{id:12345,name:'SyntheticLegacy',displayName:'Legacy setup'}]});
   }
   assert.equal(request.url,'https://challenges.cloudflare.com/turnstile/v0/siteverify');
   const {response}=await request.json();
   const [action]=response.split(':');
   const success=['asc_register','asc_verified_account'].includes(action)&&!acceptedTokens.has(response);
   if(success)acceptedTokens.add(response);
   return LocalResponse.json({success,hostname:new URL(origin).hostname,action});
  },
 };
 const worker=new Miniflare(options);
 t.after(async()=>{await worker.dispose();rmSync(persistence,{recursive:true,force:true});});
 let db=await worker.getD1Database('ACCOUNT_DB');
 for(const name of ['unified_account','passkey','passkey_recovery','passkey_backup','passkey_account_actions',
  'eslogin_gateway_budget','achievements','achievement_activity','leaderboard_visibility','profile_bio_draft',
  'profile_review','profile_review_actions','shared_profiles','account_security','verified_account']){
  const ddl=readFileSync(join(root,'migrations','asc_'+name+'_ISOLATED_QA_ONLY.sql'),'utf8');
  const [tables,...triggers]=ddl.split('-- asc-statement');
  const statements=[...tables.replace(/^--.*$/gm,'').split(';'),...triggers].map(s=>s.trim()).filter(Boolean);
  await db.batch(statements.map(s=>db.prepare(s)));
 }
 await db.prepare('INSERT INTO asc_verification_legacy_evidence VALUES(?,?,?,1)')
  .bind('12345','SyntheticLegacy','Synthetic reviewed roster').run();
 const browser=await chromium.launch({executablePath:process.env.ASC_CHROMIUM_BIN});
 t.after(()=>browser.close());
 let stepups=0,successfulAssertion,slowQueue=null;
 async function makeMobile(){
  const context=await browser.newContext({viewport:{width:320,height:720},isMobile:true,hasTouch:true,serviceWorkers:'block'});
  const page=await context.newPage();
  page.setDefaultTimeout(6000);
  await context.route('**/*',async route=>{
   const req=route.request(),url=new URL(req.url());
   if(url.origin!==origin)return route.abort();
   const headers=await req.allHeaders(),body=req.postData()??undefined;
   if(url.pathname===api+'passkey/security/options')stepups++;
   if(url.pathname===api+'verification/queue'&&slowQueue)await slowQueue;
   const response=await worker.dispatchFetch(url.href,{method:req.method(),headers,body});
   if(url.pathname===api+'passkey/security/verify'&&response.ok)successfulAssertion={url:url.href,headers,body};
   const responseHeaders=Object.fromEntries(response.headers);
   if(response.headers.has('set-cookie'))responseHeaders['set-cookie']=response.headers.getSetCookie().join('\n');
   return route.fulfill({status:response.status,headers:responseHeaders,body:Buffer.from(await response.arrayBuffer())});
  });
  const cdp=await context.newCDPSession(page);
  await cdp.send('WebAuthn.enable');
  await cdp.send('WebAuthn.addVirtualAuthenticator',{options:{protocol:'ctap2',transport:'usb',
   hasResidentKey:true,hasUserVerification:true,automaticPresenceSimulation:true,isUserVerified:true}});
  return page;
 }
 const status=(page,message)=>page.locator('#status').filter({hasText:message}).waitFor();
 function addToken(form,action){
  return form.evaluate((form,value)=>{
   const field=document.createElement('input');
   field.type='hidden';field.name='cf-turnstile-response';field.value=value;
   form.append(field);
  },action+':'+randomUUID());
 }
 async function register(page,username){
  await page.goto(origin+'/signin');
  await page.locator('#tab-register').tap();
  const form=page.locator('#register-form');
  await form.locator('[name=username]').fill(username);
  await form.locator('[name=presence]').check();
  await addToken(form,'asc_register');
  await form.locator('button[type=submit]').tap();
  await status(page,'Passkey registered');
  const arcId=(await page.locator('#arc-id').innerText()).replace(/^ArcID /,'');
  assert.match(arcId,/^[a-f0-9-]{36}$/);
  return arcId;
 }
 const owner=await makeMobile(),applicant=await makeMobile();
 const founder=await register(owner,'SyntheticFounder');
 assert.equal(await owner.locator('#verification-channel').count(),0);
 await owner.locator('#sign-out').tap();
 await status(owner,'Signed out');
 // The fixture explicitly selects the registered Founder ArcID, just as protected deployment does.
 await worker.setOptions({...options,bindings:{...options.bindings,
  ASC_VERIFIED_ACCOUNT:'protected-isolated-qa-enabled',ASC_VERIFIED_FOUNDER_ID:founder}});
 db=await worker.getD1Database('ACCOUNT_DB');
 const arcId=await register(applicant,'SyntheticApplicant');
 assert.notEqual(arcId,founder);
 await owner.goto(origin+'/signin');
 await owner.locator('#passkey-login').tap();
 await status(owner,'Signed in using a passkey');
 await owner.locator('[data-account-view="admin"]').tap();
 assert.equal(await owner.locator('#moderator-controls').isVisible(),false);
 assert.equal(await owner.locator('#moderator-profile-review').isVisible(),false);
 await owner.locator('#verification-admin > summary').tap();
 const panel=owner.locator('#verification-admin');
 const counters=panel.locator('#verification-counts'),list=panel.locator('#verification-requests');
 await counters.filter({hasText:'Pending 0'}).waitFor();
 assert.equal(await owner.locator('#administration-indicator').isVisible(),false);

 async function applyRequest(page, robloxUserId, username){
  await page.locator('[data-account-view="support"]').tap();
  await page.locator('#verification-channel > summary').tap();
  const form=page.locator('#verification-form');
  await form.locator('[name=robloxUserId]').fill(robloxUserId);
  await form.locator('[name=robloxUsername]').fill(username);
  await form.locator('[name=support]').fill('Synthetic review note with a long word '+ 'x'.repeat(110));
  await addToken(form,'asc_verified_account');
  await form.evaluate(f=>{f.requestSubmit();f.requestSubmit();});
  await status(page,'Verification request received.');
  assert.equal(await page.locator('#verification-admin').isVisible(),false);
 }
 await applyRequest(applicant,'12345','SyntheticLegacy');
 assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_verification_requests').first()).n,1);
 const search=panel.locator('#verification-filters');
 const searchID=search.locator('[name=arcId]');
 await searchID.fill('bad-id');
 await search.locator('button').tap();
 await counters.filter({hasText:'Check the fields'}).waitFor();
 await searchID.fill(arcId);
 let release;
 slowQueue=new Promise(resolve=>{release=resolve;});
 try{
  await search.locator('button').tap();
  await counters.filter({hasText:'Loading requests'}).waitFor();
 }finally{
  slowQueue=null;
  release();
 }
 await counters.filter({hasText:'Pending 1'}).waitFor();
 await panel.locator('#verification-indicator').filter({hasText:/^1$/}).waitFor();
 await owner.locator('#administration-indicator').filter({hasText:/^1$/}).waitFor();
 assert.equal(await applicant.locator('#administration-indicator').isVisible(),false);
 await list.getByText('Reviewed legacy source Synthetic reviewed roster · Participation confirmed').waitFor();
 await list.getByRole('button',{name:'Check Roblox profile'}).tap();
 await list.getByText(/Public profile matches/).waitFor();
 assert.ok(await panel.evaluate(el=>el.ownerDocument.documentElement.scrollWidth===el.ownerDocument.defaultView.innerWidth));
 assert.ok((await list.getByRole('button',{name:'Verify passkey and apply'}).boundingBox()).height>=44);

 async function review(decision,note,{approve=true}={}){
  await list.getByLabel('Action').selectOption(decision);
  await list.getByLabel('Message visible to the requester').fill(note);
  if(decision==='approve')await list.getByRole('checkbox').check();
  owner.once('dialog',dialog=>approve?dialog.accept():dialog.dismiss());
  await list.getByRole('button',{name:'Verify passkey and apply'}).tap();
  await status(owner,approve?'Verification decision saved.':'Verification decision cancelled.');
 }
 await review('review','Reviewing the QA evidence');
 await counters.filter({hasText:'Reviewing 1'}).waitFor();
 assert.equal(await panel.locator('#verification-indicator').isVisible(),false);
 assert.equal(await owner.locator('#administration-indicator').isVisible(),false);
 await review('more_info','Please add QA evidence');
 await counters.filter({hasText:'Awaiting information 1'}).waitFor();
 await applicant.locator('#verification-refresh').tap();
 await applicant.getByLabel('Additional information',{exact:true}).fill('Synthetic additional evidence');
 await applicant.getByRole('button',{name:'Send information'}).tap();
 await applicant.locator('#verification-status').filter({hasText:'Reviewing'}).waitFor();
 await search.locator('button').tap();
 await list.getByText('Synthetic additional evidence',{exact:true}).waitFor();
 const before=stepups;
 await review('approve','Reviewed the QA evidence',{approve:false});
 assert.equal(stepups,before);
 await review('approve','Reviewed the QA evidence');
 const replay=await worker.dispatchFetch(successfulAssertion.url,{method:'POST',headers:successfulAssertion.headers,body:successfulAssertion.body});
 assert.equal(replay.status,410);
 await applicant.locator('#verification-refresh').tap();
 await applicant.locator('#verification-status').filter({hasText:'Verified Account'}).waitFor();
 assert.equal((await db.prepare("SELECT count(*) AS n FROM asc_account_achievements WHERE account_id=? AND achievement_id='special_legacy_account'").bind(arcId).first()).n,0);
 await review('revoke','QA badge revoked');
 await applicant.locator('#verification-refresh').tap();
 await applicant.locator('#verification-status').filter({hasText:'Revoked'}).waitFor();
 await panel.getByText('Review History',{exact:true}).tap();
 await panel.locator('#verification-audit').getByText('Reviewed the QA evidence',{exact:true}).waitFor();

 await applicant.locator('#sign-out').tap();
 await status(applicant,'Signed out');
 const second=await register(applicant,'SyntheticSecondApplicant');
 await applyRequest(applicant,'34567','SyntheticOther');
 assert.doesNotMatch(await applicant.locator('#verification-history').innerText(),/QA badge revoked/);
 await searchID.fill(second);
 await search.locator('button').tap();
 await list.getByText('@SyntheticOther · Pending').waitFor();
 await review('deny','QA request denied');
 await applicant.locator('#verification-refresh').tap();
 await applicant.locator('#verification-status').filter({hasText:'Denied'}).waitFor();
 const states=await db.prepare('SELECT status FROM asc_verification_requests ORDER BY status').all();
 assert.deepEqual(states.results.map(r=>r.status),['denied','revoked']);

 const reviewer=await makeMobile();
 const reviewerId=await register(reviewer,'SyntheticProfileReviewer');
 await reviewer.locator('#sign-out').tap();
 await status(reviewer,'Signed out');
 await worker.setOptions({...options,bindings:{...options.bindings,
  ASC_VERIFIED_ACCOUNT:'protected-isolated-qa-enabled',ASC_VERIFIED_FOUNDER_ID:founder,
  ACCOUNT_PROFILE_MODERATOR_IDS:reviewerId}});
 db=await worker.getD1Database('ACCOUNT_DB');
 await applicant.locator('[data-account-view="sharing"]').tap();
 await applicant.locator('#leaderboard-listed').check();
 await applicant.locator('#save-leaderboard-visibility').tap();
 await status(applicant,'Visibility draft saved');
 await applicant.locator('#profile-review-section > summary').tap();
 await applicant.locator('#profile-review-consent').check();
 await applicant.locator('#profile-review-submit').tap();
 await status(applicant,'Profile review requested');

 // Grow the disposable queue past both the page limit and the display cap.
 const extra=Array.from({length:100},()=>randomUUID());
 const now=Math.floor(Date.now()/1000);
 await db.batch(extra.flatMap((id,index)=>[
  db.prepare('INSERT INTO asc_accounts(id,username,password_hash,nickname,created_at) VALUES(?,?,?,?,?)')
   .bind(id,'bulk_'+index,'unused','QA queue '+index,now),
  db.prepare('INSERT INTO asc_account_leaderboard_visibility VALUES(?,1,1,0,?)').bind(id,now),
  db.prepare('INSERT INTO asc_account_profile_review(account_id,request_id,nickname,banner_color,bio,submitted_at) VALUES(?,?,?,?,?,?)')
   .bind(id,randomUUID(),'QA queue '+index,'#102757','',now),
 ]));
 await reviewer.goto(origin+'/signin');
 await reviewer.locator('#passkey-login').tap();
 await status(reviewer,'Signed in using a passkey');
 const adminBadge=reviewer.locator('#administration-indicator');
 const profileBadge=reviewer.locator('#profile-review-indicator');
 await adminBadge.filter({hasText:/^99\+$/}).waitFor();
 assert.equal(await adminBadge.getAttribute('aria-label'),'Administration queue items: 101');
 assert.equal(await reviewer.locator('#moderator-profile-queue article').count(),0);
 await reviewer.locator('[data-account-view="admin"]').tap();
 assert.equal(await reviewer.locator('#verification-admin').isVisible(),false);
 assert.equal(await reviewer.locator('#moderator-controls').isVisible(),false);
 assert.equal(await owner.locator('#moderator-profile-review').isVisible(),false);
 assert.equal(await applicant.locator('[data-account-view="admin"]').isVisible(),false);
 await reviewer.locator('#moderator-profile-review > summary').tap();
 const profileQueue=reviewer.locator('#moderator-profile-queue');
 const refreshQueue=async()=>{
  await reviewer.locator('#load-profile-review-queue').tap();
  await status(reviewer,'Profile queue refreshed.');
 };
 await refreshQueue();
 assert.equal(await profileQueue.locator('article').count(),30);
 assert.equal(await profileBadge.getAttribute('aria-label'),'Profile review queue items: 101');
 for(const [width,height] of [[320,720],[740,360],[1280,900]]){
  await reviewer.setViewportSize({width,height});
  assert.equal(await reviewer.evaluate(()=>document.documentElement.scrollWidth<=innerWidth),true);
  assert.equal(await profileBadge.isVisible(),true);
 }
 await reviewer.setViewportSize({width:320,height:720});
 await db.batch(extra.map(id=>db.prepare('DELETE FROM asc_account_profile_review WHERE account_id=?').bind(id)));
 await refreshQueue();
 const requested=await db.prepare('SELECT nickname,decision FROM asc_account_profile_review WHERE account_id=?').bind(second).first();
 assert.equal(requested.decision,'pending');
 await profileQueue.getByText(requested.nickname,{exact:true}).waitFor();
 await profileBadge.filter({hasText:/^1$/}).waitFor();
 await adminBadge.filter({hasText:/^1$/}).waitFor();
 await profileQueue.getByRole('button',{name:'Deny profile'}).tap();
 await status(reviewer,'Profile review saved.');
 assert.equal(await profileBadge.isVisible(),false);
 assert.equal(await adminBadge.isVisible(),false);
 await applicant.locator('#profile-review-refresh').tap();
 await status(applicant,'Profile review refreshed.');
 assert.match(await applicant.locator('#profile-review-status').textContent(),/Review denied/);
 await applicant.locator('#profile-review-withdraw').tap();
 await status(applicant,'Profile review withdrawn.');
 await applicant.locator('#profile-review-consent').check();
 await applicant.locator('#profile-review-submit').tap();
 await status(applicant,'Profile review requested');
 await refreshQueue();
 await adminBadge.filter({hasText:/^1$/}).waitFor();
 await reviewer.locator('#sign-out').tap();
 await status(reviewer,'Signed out');
 assert.equal(await adminBadge.textContent(),'');
 assert.equal(await profileBadge.textContent(),'');
 await reviewer.goto(origin+'/signin');
 await reviewer.locator('#passkey-login').tap();
 await status(reviewer,'Signed in using a passkey');
 await adminBadge.filter({hasText:/^1$/}).waitFor();
 await reviewer.locator('[data-account-view="admin"]').tap();
 await reviewer.locator('#moderator-profile-review > summary').tap();
 await refreshQueue();
 await profileQueue.getByRole('button',{name:'Approve profile'}).tap();
 await status(reviewer,'Profile review saved.');
 assert.equal(await profileBadge.isVisible(),false);
 assert.equal(await adminBadge.isVisible(),false);
 assert.equal((await db.prepare('SELECT decision FROM asc_account_profile_review WHERE account_id=?').bind(second).first()).decision,'approved');
 assert.equal((await db.prepare('SELECT count(*) AS n FROM asc_account_profile_shares').first()).n,0);
 await reviewer.locator('#sign-out').tap();
 await status(reviewer,'Signed out');
 assert.equal(await adminBadge.textContent(),'');
 assert.equal(await profileBadge.textContent(),'');
 assert.equal(await reviewer.locator('#moderator-profile-queue').textContent(),'');
 assert.equal(await reviewer.locator('#recovery-code-list').textContent(),'');

 // Reuse the disposable browser as feedback-only moderator, without Profile or Account Moderator permissions.
 await worker.setOptions({...options,bindings:{...options.bindings,
  ASC_VERIFIED_ACCOUNT:'protected-isolated-qa-enabled',ASC_VERIFIED_FOUNDER_ID:founder,
  ACCOUNT_FEEDBACK_MODERATOR_IDS:reviewerId}});
 db=await worker.getD1Database('ACCOUNT_DB');
 const feedbackId=randomUUID(),ownFeedbackId=randomUUID(),appealId=randomUUID();
 await db.batch([
  ...[[feedbackId,second,'Other QA feedback'],[ownFeedbackId,reviewerId,'Own QA feedback']].flatMap(([id,owner,topic])=>[
   db.prepare("INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at) VALUES(?,?,'feedback','reviewing','Synthetic QA feedback',?)").bind(id,owner,now),
   db.prepare("INSERT INTO asc_account_feedback_details(case_id,topic) VALUES(?,?)").bind(id,topic),
  ]),
  db.prepare("INSERT INTO asc_account_cases(id,account_id,kind,status,reason,created_at) VALUES(?,?,'violation','reviewing','Unrelated appeal',?)").bind(appealId,second,now),
 ]);
 await reviewer.goto(origin+'/signin');
 await reviewer.locator('#passkey-login').tap();
 await status(reviewer,'Signed in using a passkey');
 await adminBadge.filter({hasText:/^1$/}).waitFor();
 await reviewer.locator('[data-account-view="admin"]').tap();
 assert.equal(await reviewer.locator('#moderator-profile-review').isVisible(),false);
 assert.equal(await reviewer.locator('#verification-admin').isVisible(),false);
 assert.equal(await reviewer.locator('#moderator-heading').innerText(),'Feedback Moderation');
 assert.equal(await reviewer.locator('#moderation-form').isVisible(),false);
 await reviewer.locator('#moderator-controls > summary').tap();
 await reviewer.locator('#load-moderation').tap();
 await status(reviewer,'Review queue refreshed.');
 const feedbackQueue=reviewer.locator('#review-queue');
 await feedbackQueue.getByText('Other QA feedback',{exact:true}).waitFor();
 assert.doesNotMatch(await feedbackQueue.innerText(),/Own QA feedback|Unrelated appeal|ArcID/);
 assert.equal(await reviewer.locator('#active-users').textContent(),'');
 await feedbackQueue.getByRole('button',{name:'Approve',exact:true}).tap();
 await status(reviewer,'Review saved.');
 assert.equal(await adminBadge.isVisible(),false);
 assert.equal((await db.prepare('SELECT status FROM asc_account_cases WHERE id=?').bind(feedbackId).first()).status,'approved');
 assert.equal((await db.prepare('SELECT status FROM asc_account_cases WHERE id=?').bind(ownFeedbackId).first()).status,'reviewing');
 assert.equal((await db.prepare('SELECT status FROM asc_account_cases WHERE id=?').bind(appealId).first()).status,'reviewing');
 await reviewer.locator('#sign-out').tap();
 await status(reviewer,'Signed out');
 assert.equal(await adminBadge.textContent(),'');
 assert.equal(await feedbackQueue.textContent(),'');
});
