// Isolated Account QA: native WebAuthn credential ceremony and existing pairing.
// No secrets, passwords or private keys are exposed to this script.
(() => {
 'use strict';
 const byId=id=>document.getElementById(id);
 const status=text=>{byId('status').textContent=String(text||'')};
 let busy=false;
 const errMessages={
  challenge_expired:'That passkey attempt expired. Start again.',
  username_unavailable:'That username cannot be registered.',
  verification_required:'Complete the verification challenge.',
  passkey_verification_failed:'The passkey could not be verified.',
  rate_limited:'Too many attempts. Try again later.',
  verification_active:'An active request or approved badge already exists for this ArcID.',
  verification_key_conflict:'The request was changed. Refresh the history before submitting again.',
  verification_capacity:'The verification service is temporarily at capacity.',
  verification_cooldown:'Verification requests are temporarily limited.',
  session_expired:'Session expired. Sign in again.',
  pairing_unavailable:'The pairing code is invalid or expired.',
  pairing_passkey_required:'Select Sign in and verify with your passkey before approving a Loader pairing.',
  migration_unavailable:'Migration unavailable. Check your account link and try again.',
  recovery_failed:'That account or recovery code could not be verified.',
  verification_unavailable:'Verification is temporarily unavailable.',
  account_qa_provisioning:'This Account QA service is not ready yet.',
  account_banned:'This account is restricted from making that change.',
  no_status_change:'That item is no longer available for this action.',
  image_unavailable:'Enter an asset ID with a public Roblox thumbnail.',
  invalid_input:'Check the fields and try again.',
  appeal_unavailable:'That violation is unavailable for appeal.',
  forbidden:'You do not have access to that action.',
 };
 async function post(route,data={}){
  const res=await fetch('/api/v1/accounts/'+route,{
   method:'POST',credentials:'same-origin',headers:{'Content-Type':'application/json'},
   body:JSON.stringify(data),signal:AbortSignal.timeout(12000),redirect:'error',
  });
  const result=await res.json();
  if(!res.ok||result.ok!==true){
   const delay=Number(res.headers?.get('Retry-After'));
   const retry=delay>0?' Try again in about '+Math.ceil(delay/60)+' minute(s).':'';
   const error=new Error((errMessages[result.code]||'Request could not be completed.')+retry);
   error.code=result.code;
   throw error;
  }
  return result;
 }
 const decode=value=>{
  const base64=value.replace(/-/g,'+').replace(/_/g,'/')+'='.repeat((4-value.length%4)%4);
  return Uint8Array.from(atob(base64),c=>c.charCodeAt(0));
 };
 const encode=data=>{
  const bytes=new Uint8Array(data),chunk=0x4000;
  let binary='';
  for(let i=0;i<bytes.length;i+=chunk)binary+=String.fromCharCode(...bytes.subarray(i,i+chunk));
  return btoa(binary).replace(/\+/g,'-').replace(/\//g,'_').replace(/=+$/,'');
 };
 const checkPasskey=()=>{
  if(!window.isSecureContext||typeof window.PublicKeyCredential!=='function'||!navigator.credentials)
   throw new Error('This browser does not support passkeys on this secure page.');
 };
 // Only for backup registration. Keep the server's WebAuthn excludeCredentials
 // check intact; the error is expected if the same authenticator is selected.
 function backupCreationError(error){
  const message=String(error?.message||'');
  if(error?.name==='InvalidStateError'||
     /authenticator that contains one of the credentials already registered/i.test(message))
   return new Error('This passkey manager already has a passkey for your account. Use another trusted authenticator to add a backup. Your existing passkey is unchanged.');
  return error;
 }
 function registrationOptions(json){
  if(typeof PublicKeyCredential.parseCreationOptionsFromJSON==='function')
   return PublicKeyCredential.parseCreationOptionsFromJSON(json);
  return {...json,challenge:decode(json.challenge),
   user:{...json.user,id:decode(json.user.id)},
   excludeCredentials:(json.excludeCredentials||[]).map(x=>({...x,id:decode(x.id)}) )};
 }
 function authenticationOptions(json){
  if(typeof PublicKeyCredential.parseRequestOptionsFromJSON==='function')
   return PublicKeyCredential.parseRequestOptionsFromJSON(json);
  return {...json,challenge:decode(json.challenge),
   allowCredentials:(json.allowCredentials||[]).map(x=>({...x,id:decode(x.id)}) )};
 }
 function credentialJSON(cred){
  if(typeof cred.toJSON==='function')return cred.toJSON();
  const response={clientDataJSON:encode(cred.response.clientDataJSON)};
  if(cred.response.attestationObject){
   response.attestationObject=encode(cred.response.attestationObject);
   response.transports=typeof cred.response.getTransports==='function'?cred.response.getTransports():[];
  }else{
   response.authenticatorData=encode(cred.response.authenticatorData);
   response.signature=encode(cred.response.signature);
   response.userHandle=cred.response.userHandle?encode(cred.response.userHandle):null;
  }
  return {id:cred.id,rawId:encode(cred.rawId),type:cred.type,response,
   clientExtensionResults:cred.getClientExtensionResults(),authenticatorAttachment:cred.authenticatorAttachment};
 }
 // Three explicit UI pages: /login (welcome), /signin (Passkey), /myaccount (session-verified).
 // Register and Recovery are subviews of Sign In, not new top-level pages.
 // Presentation-only section navigation. Never modifies permission-controlled hidden attributes.
 const sectionNav=byId('account-sections');
 let accountView='overview';
 const sectionLabels={overview:'Account overview',profile:'Profile & Bio',sharing:'Review & sharing',pairing:'ESLogin pairing',achievements:'Your achievements',security:'Security & privacy',support:'Feedback & support',admin:'Administration',all:'All account sections'};
 const profileModeration=byId('moderator-profile-review');
 const accountModeration=byId('moderator-controls');
 let verificationPending=0,profilePending=0,profileQueueRead=0,moderationPending=0,moderationRead=0;
 // Scoped actionable queue snapshots, not unread messages.
 function renderQueueBadge(id,count,label){
  const el=byId(id);
  if(!el)return;
  const valid=Number.isSafeInteger(count)&&count>0;
  el.textContent=valid?(count>99?'99+':String(count)):'';
  el.hidden=!valid;
  el.setAttribute?.('aria-label',valid?label+': '+count:'');
 }
 function syncQueueBadges(){
  const v=byId('verification-admin')?.hidden===false?verificationPending:0;
  const p=profileModeration?.hidden===false?profilePending:0;
  const m=accountModeration?.hidden===false?moderationPending:0;
  renderQueueBadge('verification-indicator',v,'Pending verification requests');
  renderQueueBadge('profile-review-indicator',p,'Profile review queue items');
  renderQueueBadge('account-moderation-indicator',m,'Account moderation queue items');
  renderQueueBadge('administration-indicator',v+p+m,'Administration queue items');
 }
 function selectAccountView(view,openFirst=false){
  const buttons=[...sectionNav.querySelectorAll('button[data-account-view]')];
  if(!buttons.some(b=>b.dataset.accountView===view&&!b.hidden))view='overview';
  accountView=view;
  for(const b of buttons)b.setAttribute('aria-pressed',String(b.dataset.accountView===view));
  const groups=[...byId('account').querySelectorAll('[data-account-group]')];
  for(const node of groups)node.toggleAttribute('data-account-inactive',view!=='all'&&!node.dataset.accountGroup.split(' ').includes(view));
  byId('account-section-label').textContent=sectionLabels[view];
  if(openFirst&&view!=='all'){
   const first=groups.find(node=>!node.hasAttribute('data-account-inactive')&&node.tagName==='DETAILS'&&!node.hidden);
   if(first)first.open=true;
  }
 }
 function syncAccountNavigation(){
  const admin=sectionNav.querySelector('[data-account-view="admin"]');
  const visible=[byId('moderator-controls'),profileModeration,byId('verification-admin')].some(node=>node&&!node.hidden);
  byId('moderator').hidden=admin.hidden=!visible;
  if(admin.hidden&&accountView==='admin')selectAccountView('overview');
  syncQueueBadges();
 }
 sectionNav.onclick=event=>{
  const button=event.target.closest('button[data-account-view]');
  if(!button||button.hidden)return;
  selectAccountView(button.dataset.accountView,true);
  if(accountView==='sharing')void refreshProfileWorkflow();
  if(accountView==='admin'){
   void loadProfileModeration().catch(()=>{});
   void loadModeration().catch(()=>{});
  }
 };
 let authenticated=false;
 let accountId=null, editId=null, achievementGeneration=0;
 let cancellationOptions=null;
 let openAccountLeaderboard=window.location.hash==='#account-leaderboard';
 const legacyReturn=window.location.hash;
 let openLegacyNotice=legacyReturn==='#legacy-migration'||legacyReturn==='#roblox-link-unavailable';
 const paths={home:'/login',login:'/signin',register:'/signin#register',
  recover:'/signin#recover',account:'/myaccount',deletion:'/signin'};
 function show(which,replace=false){
  if(which==='account'&&!authenticated)which='login';
  byId('landing').hidden=which!=='home';
  byId('sign-in').hidden=which!=='login';
  byId('registration').hidden=which!=='register';
  byId('recovery').hidden=which!=='recover';
  byId('account').hidden=which!=='account';
  const pending=byId('pending-deletion');
  if(pending)pending.hidden=which!=='deletion';
  byId('tab-account').hidden=!authenticated;
  byId('tab-register').hidden=which==='account'||which==='home';
  byId('tab-recovery').hidden=which==='account'||which==='home';
  const route=paths[which]||'/login';
  if(window.location.pathname+window.location.hash!==route){
   (replace?window.history.replaceState:window.history.pushState).call(
    window.history,{page:which},'',route);
  }
 }
 function previewImage(id,url){
  const image=byId(id);
  image.hidden=typeof url!=='string'||!/^https:\/\/[a-z0-9-]+\.rbxcdn\.com\//i.test(url);
  if(!image.hidden)image.src=url;
 }
 function account(info,{canModerate=false,canReviewFeedback=false,canReviewProfiles=false}={},keepView=false){
  if(!info||typeof info.username!=='string'||typeof info.nickname!=='string')
   throw new Error('Account session was not verified.');
  authenticated=true;
  accountId=info.id||null;
  achievementGeneration++;
  hideRecoveryCodes();
  clearAchievements();
  clearBioDraft();
  clearLeaderboardDraft();
  clearAccountLeaderboard();
  byId('identity').textContent=info.nickname+' (@'+info.username+')';
  byId('arc-id').textContent=accountId?'ArcID '+accountId:'';
  byId('profile-nickname').value=info.nickname;
  byId('profile-image').value=info.image||'';
  byId('profile-banner-id').value=info.banner||'';
  const color=/^#[0-9a-f]{6}$/i.test(info.bannerColor||'')?info.bannerColor:'#102757';
  byId('profile-color').value=color;
  if(byId('profile-banner').style)byId('profile-banner').style.backgroundColor=color;
  previewImage('avatar-image',info.imageThumbnail);
  previewImage('banner-image',info.bannerThumbnail);
  accountModeration.hidden=canModerate!==true&&canReviewFeedback!==true;
  byId('moderation-form').hidden=canModerate!==true;
  const moderationHeading=byId('moderator-heading');
  if(moderationHeading)moderationHeading.textContent=canModerate===true?'Account Moderation':'Feedback Moderation';
  moderationRead++;
  moderationPending=0;
  byId('review-queue').textContent='';
  byId('active-users').textContent='';
  profileQueueRead++;
  profilePending=0;
  if(profileModeration)profileModeration.hidden=canReviewProfiles!==true;
  clearVerification();
  if(verificationChannel){
   verificationChannel.hidden=info.status!=='normal';
   if(!verificationChannel.hidden)void refreshVerification();
  }
  const profileQueue=byId('moderator-profile-queue');if(profileQueue)profileQueue.textContent='';
  byId('profile-form').hidden=info.status==='banned';
  byId('feedback-form').hidden=info.status==='banned';
  syncAccountNavigation();
  if(!keepView)selectAccountView(openAccountLeaderboard?'sharing':'overview');
  show('account');
  void loadProfileModeration(true).catch(()=>{});
  void loadModeration(true).catch(()=>{});
  if(openLegacyNotice){
   openLegacyNotice=false;
   const upgrade=byId('legacy-migration');
   if(upgrade){
    upgrade.open=true;
    upgrade.scrollIntoView?.({block:'nearest'});
   }
  }
  const accountLeaderboard=byId('account-leaderboard');
  if(accountLeaderboard){
   accountLeaderboard.hidden=info.status!=='normal';
   if(openAccountLeaderboard&&!accountLeaderboard.hidden){
    accountLeaderboard.open=true;
    accountLeaderboard.scrollIntoView();
   }
  }
  openAccountLeaderboard=false;
  if(accountId)void loadCases().catch(()=>{});
 }
 function displayRecoveryCodes(codes){
  const valid=Array.isArray(codes)&&codes.length===8&&codes.every(x=>/^[0-9a-f]{32}$/.test(x));
  if(!valid)throw new Error('Recovery codes were not issued correctly. Do not sign out.');
  byId('recovery-code-list').textContent=codes.join('\n');
  byId('recovery-codes').hidden=false;
  byId('recovery-codes').scrollIntoView?.({block:'nearest'});
 }
 function hideRecoveryCodes(){
  byId('recovery-code-list').textContent='';
  byId('recovery-codes').hidden=true;
 }
 const copyCodes=byId('copy-recovery-codes'),downloadCodes=byId('download-recovery-codes'),hideCodes=byId('hide-recovery-codes');
 if(copyCodes)copyCodes.onclick=()=>action(async()=>{
  const text=byId('recovery-code-list').textContent;
  if(text){await navigator.clipboard.writeText(text);status('Recovery codes copied.');}
 });
 if(downloadCodes)downloadCodes.onclick=()=>{
  const text=byId('recovery-code-list').textContent;
  if(!text)return;
  const url=URL.createObjectURL(new Blob([text+'\n'],{type:'text/plain'}));
  const link=document.createElement('a');
  link.href=url;link.download='ArcScriptCenter-Recovery-Codes.txt';
  link.click();
  setTimeout(()=>URL.revokeObjectURL(url),1000);
 };
 if(hideCodes)hideCodes.onclick=hideRecoveryCodes;
 window.addEventListener('pagehide',hideRecoveryCodes);
 async function action(fn){
  if(busy)return;
  busy=true;status('Working…');
  for(const b of document.querySelectorAll('button'))b.disabled=true;
  try{await fn()}catch(error){status(error.message||'Request failed')}
  finally{
   for(const b of document.querySelectorAll('button'))b.disabled=false;
   busy=false;
   syncLegacyButtons();
  }
 }
 const field=(form,name)=>String(form.get(name)||'').trim();
 const append=(parent,tag,text)=>{
  const node=document.createElement(tag);
  node.textContent=text;
  parent.append(node);
  return node;
 };
 const button=(parent,label,fn)=>{
  const control=append(parent,'button',label);
  control.type='button';
  control.className='secondary';
  control.onclick=fn;
 };
 const stateLabels={open:'Not appealed yet',reviewing:'Reviewing',approved:'Approved',denied:'Denied',closed:'Closed'};
 const stateOrder={open:0,reviewing:1,denied:2,approved:3,closed:4};
 function caseCard(parent,item,heading){
  const card=append(parent,'article','');
  append(card,'strong',heading);
  const state=append(card,'p',stateLabels[item.status]||item.status);
  state.dataset.caseStatus=item.status;
  if(item.reason)append(card,'p',item.reason);
  if(item.moderatorMessage)append(card,'p',item.moderatorMessage);
  return card;
 }
 function resetFeedback(){
  editId=null;
  byId('feedback-form').reset();
  byId('send-feedback').textContent='Submit Feedback';
  byId('cancel-feedback-edit').hidden=true;
 }
 async function loadCases(){
  const owner=accountId;
  const data=await post('history');
  if(accountId!==owner||!authenticated)return;
  const feedback=byId('feedback-history'),violations=byId('violations');
  feedback.replaceChildren();
  violations.replaceChildren();
  const entries=data.cases.filter(item=>item.kind==='feedback');
  if(!entries.length)append(feedback,'p','No Feedback history.');
  for(const item of entries){
   const card=caseCard(feedback,item,item.topic||'Feedback');
   if(item.importedLegacy){append(card,'p','Imported legacy record');continue;}
   if(item.status!=='reviewing'||!item.topic||byId('feedback-form').hidden)continue;
   button(card,'Edit',()=>{
    editId=item.id;
    byId('feedback-topic').value=item.topic;
    byId('feedback-description').value=item.reason;
    byId('send-feedback').textContent='Save edit';
    byId('cancel-feedback-edit').hidden=false;
    byId('feedback-topic').focus();
   });
   button(card,'Remove',()=>action(async()=>{
    await post('feedback/manage',{action:'remove',id:item.id});
    if(editId===item.id)resetFeedback();
    await loadCases();
    status('Feedback removed.');
   }));
  }
  byId('violation-history').hidden=data.notices.length===0;
  for(const item of [...data.notices].sort((a,b)=>stateOrder[a.status]-stateOrder[b.status])){
   const card=caseCard(violations,item,item.kind==='ban'?'Ban in-game':'Violation');
   if(item.importedLegacy){
    append(card,'p','Imported legacy record');
    if(item.legacyAppeal)append(card,'p',item.legacyAppeal);
   }
   if(!item.canAppealAgain)continue;
   const form=append(card,'form','');
   const label=append(form,'label','Appeal');
   const description=append(label,'textarea','');
   description.required=true;
   description.minLength=50;
   description.maxLength=1500;
   const submit=append(form,'button','Submit appeal');
   submit.type='submit';
   form.onsubmit=e=>{
    e.preventDefault();
    action(async()=>{
     await post('appeal',{id:item.id,description:description.value.trim()});
     await loadCases();
     status('Appeal submitted for review.');
    });
   };
  }
 }
 async function stepUp(request,route='passkey/action'){
  checkPasskey();
  const {options}=await post(route+'/options',request);
  const credential=await navigator.credentials.get({publicKey:authenticationOptions(options)});
  if(!credential)throw new Error('Passkey verification was cancelled.');
  return post(route+'/verify',{response:credentialJSON(credential)});
 }
 const securityAction=request=>stepUp(request,'passkey/security');
 const verificationChannel=byId('verification-channel'),verificationAdmin=byId('verification-admin');
 const verificationForm=byId('verification-form'),verificationFilters=byId('verification-filters');
 const verificationStatuses={pending:'Pending',reviewing:'Reviewing',additional_information:'Additional Information Required',
  approved:'Approved',denied:'Denied',revoked:'Revoked'};
 const verificationActions={review:'Mark Reviewing',more_info:'Request additional information',approve:'Approve',
  deny:'Deny',revoke:'Revoke badge',restrict:'Restrict verification submissions',lift_restriction:'Lift verification restriction'};
 let verificationAttempt=null,verificationOffset=0,verificationFilter={},verificationRead=0,verificationQueueRead=0;
 function clearVerification(){
  verificationRead++;
  verificationQueueRead++;
  verificationPending=0;
  if(!verificationChannel){syncQueueBadges();return;}
  verificationChannel.hidden=true;
  verificationAdmin.hidden=true;
  verificationAttempt=null;
  verificationOffset=0;
  verificationFilter={};
  verificationForm.reset();
  verificationFilters.reset();
  for(const id of ['verification-status','verification-history','verification-requests','verification-audit','verification-counts',
   'verification-indicator'])byId(id).replaceChildren();
  byId('verification-next').hidden=true;
  syncQueueBadges();
 }
 function verificationHistory(target,events){
  target.replaceChildren();
  for(const event of events){
   const row=append(target,'article','');
   append(row,'strong',verificationActions[event.action]||event.action.replaceAll('_',' '));
   append(row,'p',new Date(event.at*1000).toLocaleString()+' · '+verificationStatuses[event.status]);
   if(event.arcId)append(row,'p','ArcID '+event.arcId+' · Actor '+event.actorId+' · Request '+event.requestId);
   if(event.message)append(row,'p',event.message);
  }
 }
 async function refreshVerification(){
  if(!verificationChannel||verificationChannel.hidden||!authenticated)return;
  const owner=accountId,read=++verificationRead;
  const current=()=>authenticated&&accountId===owner&&read===verificationRead;
  const label=byId('verification-status');
  label.textContent='Loading verification status…';
  const result=await post('verification/status').catch(error=>{
   if(current())label.textContent=error.message;
   return null;
  });
  if(!current()||!result)return;
  verificationAdmin.hidden=!result.canReview;
  if(verificationAdmin.hidden){verificationPending=0;verificationQueueRead++;}
  syncAccountNavigation();
  const latest=result.requests[0];
  label.textContent=result.verified?'Verified Account':latest?verificationStatuses[latest.status]:'No verification request yet.';
  verificationForm.hidden=result.requests.some(item=>['pending','reviewing','additional_information','approved'].includes(item.status));
  const history=byId('verification-history');
  verificationHistory(history,result.events);
  const followup=result.requests.find(item=>item.status==='additional_information');
  if(followup){
   const form=document.createElement('form');
   const field=append(form,'label','Additional information');
   const message=append(field,'textarea','');
   message.required=true;message.maxLength=1000;
   const send=append(form,'button','Send information');
   send.type='submit';
   form.onsubmit=e=>{e.preventDefault();action(async()=>{
    await post('verification/followup',{id:followup.id,revision:followup.revision,message:message.value.trim()});
    await refreshVerification();
   });};
   history.prepend(form);
  }
  if(result.canReview)void refreshVerificationQueue();
 }
 async function refreshVerificationQueue(){
  const owner=accountId,read=++verificationQueueRead;
  const current=()=>authenticated&&accountId===owner&&read===verificationQueueRead&&!verificationAdmin.hidden;
  const counts=byId('verification-counts'),next=byId('verification-next');
  counts.textContent='Loading requests…';
  const data=await post('verification/queue',{...verificationFilter,offset:verificationOffset}).catch(error=>{
   if(current())counts.textContent=error.message;
   return null;
  });
  if(!current()||!data)return false;
  counts.textContent='Pending '+(data.counts.pending||0)+' · Reviewing '+(data.counts.reviewing||0)+
   ' · Awaiting information '+(data.counts.additional_information||0)+' · Rate-limited today '+data.spamBlockedToday;
  verificationPending=Number.isSafeInteger(data.counts.pending)&&data.counts.pending>0?data.counts.pending:0;
  syncQueueBadges();
  const list=byId('verification-requests');
  list.replaceChildren();
  if(!data.requests.length)append(list,'p','No verification requests match.');
  next.hidden=!data.hasMore;
  verificationHistory(byId('verification-audit'),data.events);
  for(const item of data.requests){
   const card=append(list,'article','');
   append(card,'strong','@'+item.robloxUsername+' · '+verificationStatuses[item.status]);
   append(card,'p','ArcID '+item.arcId+' · Roblox UserId '+item.robloxUserId);
   if(item.support)append(card,'p',item.support);
   if(item.message)append(card,'p',item.message);
   append(card,'p',item.legacySource
    ?'Reviewed legacy source '+item.legacySource+' · Participation '+(item.legacyParticipant?'confirmed':'unconfirmed')
    :'Reviewed legacy evidence unavailable.');
   if(item.restrictedUntil>Date.now()/1000)append(card,'p','Verification submissions restricted until '+new Date(item.restrictedUntil*1000).toLocaleString());
   const actions={
    pending:['review','more_info','approve','deny'],reviewing:['more_info','approve','deny'],
    additional_information:['deny'],approved:['revoke'],denied:[],revoked:[],
   }[item.status];
   if(item.arcId===owner||!actions)continue;
   const check=append(card,'button','Check Roblox profile');
   check.type='button';check.className='secondary';
   const checkResult=append(card,'p','');
   checkResult.setAttribute('role','status');
   check.onclick=()=>action(async()=>{
    const {consistency}=await post('verification/profile',{id:item.id,arcId:item.arcId});
    const messages={match:'Public profile matches the account details. Ownership still requires independent evidence.',
     no_match:'The public profile details do not match.',unavailable:'Public profile lookup is temporarily unavailable.'};
    checkResult.textContent=messages[consistency]||messages.unavailable;
   });
   const decisionForm=append(card,'form','');
   const select=append(append(decisionForm,'label','Action'),'select','');
   for(const name of [...actions,'restrict',...(item.restrictedUntil>Date.now()/1000?['lift_restriction']:[])]){
    const option=append(select,'option',verificationActions[name]);option.value=name;
   }
   const durationLabel=append(decisionForm,'label','Restriction duration');
   const duration=append(durationLabel,'select','');
   for(const [name,seconds] of [['1 hour',3600],['24 hours',86400],['7 days',604800]]){
    const option=append(duration,'option',name);option.value=String(seconds);
   }
   const note=append(append(decisionForm,'label','Message visible to the requester'),'textarea','');
   note.required=true;note.maxLength=1000;
   const evidenceLabel=append(decisionForm,'label','');
   evidenceLabel.className='choice';
   const evidence=append(evidenceLabel,'input','');
   evidence.type='checkbox';
   append(evidenceLabel,'span','I checked ArcScriptCenter account control and reviewed the supporting evidence.');

   const apply=append(decisionForm,'button','Verify passkey and apply');
   apply.type='submit';
   const syncDecision=()=>{
    durationLabel.hidden=select.value!=='restrict';
    evidenceLabel.hidden=select.value!=='approve';
    evidence.required=select.value==='approve';
    evidence.checked=false;
   };
   select.onchange=syncDecision;syncDecision();
   decisionForm.onsubmit=e=>{e.preventDefault();action(async()=>{
    const decision=select.value;
    if(!window.confirm(verificationActions[decision]+' for @'+item.robloxUsername+'?')){
     status('Verification decision cancelled.');
     return;
    }
    try{
     await securityAction({action:'verification_review',id:item.id,arcId:item.arcId,revision:item.revision,
      decision,message:note.value.trim(),duration:decision==='restrict'?Number(duration.value):0,
      ...(decision==='approve'?{evidenceReviewed:evidence.checked}:{})});
    }catch(error){
     if(current()){counts.textContent=error.message;verificationPending=0;syncQueueBadges();}
     throw error;
    }
    const refreshed=await refreshVerificationQueue();
    status(refreshed?'Verification decision saved.':'Verification decision saved. Refresh the queue to see it.');
   });};
  }
  return true;
 }
 if(verificationChannel){
  byId('verification-refresh').onclick=()=>action(refreshVerification);
  verificationForm.onsubmit=e=>{e.preventDefault();action(async()=>{
   const form=new FormData(verificationForm);
   const fields={robloxUserId:String(form.get('robloxUserId')),robloxUsername:String(form.get('robloxUsername')),
    support:String(form.get('support')).trim()};
   const fingerprint=JSON.stringify(fields);
   if(verificationAttempt?.fingerprint!==fingerprint)verificationAttempt={fingerprint,id:crypto.randomUUID()};
   const owner=accountId,label=byId('verification-status');
   label.textContent='Submitting verification request…';
   try{
    await post('verification/submit',{...fields,id:verificationAttempt.id,turnstile:String(form.get('cf-turnstile-response')||'')});
    verificationAttempt=null;
    verificationForm.reset();
    await refreshVerification();
    status('Verification request received.');
   }catch(error){
    if(authenticated&&accountId===owner)label.textContent=error.message;
    throw error;
   }finally{window.turnstile?.reset('#verification-challenge');}
  });};
  verificationFilters.onsubmit=e=>{e.preventDefault();action(async()=>{
   const form=new FormData(verificationFilters);
   verificationFilter={arcId:String(form.get('arcId')).trim().toLowerCase(),status:String(form.get('status'))};
   verificationOffset=0;
   await refreshVerificationQueue();
  });};
  byId('verification-next').onclick=()=>action(async()=>{
   verificationOffset+=25;
   if(!await refreshVerificationQueue())verificationOffset-=25;
  });
 }
 const legacyLink=byId('legacy-link'),legacyRefresh=byId('legacy-refresh'),legacyConsent=byId('legacy-consent');
 const legacyConfirm=byId('legacy-confirm'),legacySection=legacyLink&&byId('legacy-migration');
 let legacyRevision=null,legacyCanLink=false;
 function syncLegacyButtons(){
  if(!legacySection)return;
  legacyLink.disabled=busy||!legacyCanLink||!legacyConsent.checked;
  legacyConfirm.disabled=busy||!legacyRevision;
 }
 function clearLegacy(){
  if(!legacySection)return;
  legacyRevision=null;legacyCanLink=false;
  legacyLink.disabled=true;legacyConsent.checked=false;legacyConfirm.disabled=true;
  byId('legacy-preview').textContent='';
  byId('legacy-status').textContent='Verification required';
 }
 async function loadLegacy(){
  clearLegacy();
  const owner=accountId;
  const result=await post('legacy/preview');
  if(!authenticated||owner!==accountId)return;
  const labels={not_linked:'Not linked',unavailable:'Migration unavailable',no_records:'No eligible legacy records',
   ready:'Legacy records found. Ready to migrate.',already_migrated:'Already migrated'};
  byId('legacy-status').textContent=labels[result.state]||labels.unavailable;
  legacyCanLink=result.linkAvailable===true&&!result.linked;
  if(legacyCanLink)byId('legacy-status').textContent='Not linked. Verification required.';
  if(result.state==='ready'&&result.preview){
   const p=result.preview;
   byId('legacy-preview').textContent=
    'Usage Time after migration: '+p.usageAfter+' seconds. Current streak: '+p.currentStreak+' days. '+
    'Verified activity dates: '+p.activityDays+'. Prior awards: '+p.earnedAwards+'. Eligible cases: '+p.cases+'.';
   legacyRevision=result.revision;
   legacyConfirm.disabled=false;
  }
 }
 if(legacySection){
  legacyRefresh.onclick=()=>action(loadLegacy);
  legacyConsent.onchange=syncLegacyButtons;
  legacyLink.onclick=()=>action(async()=>{
   if(!legacyCanLink||!legacyConsent.checked)return;
   const result=await securityAction({action:'link_roblox',consent:true});
   const url=new URL(result.authorizationUrl);
   if(url.origin!=='https://apis.roblox.com'||url.pathname!=='/oauth/v1/authorize')throw new Error('Migration unavailable.');
   window.location.assign(url.href);
  });
  legacyConfirm.onclick=()=>action(async()=>{
   if(!legacyRevision)return;
   const result=await securityAction({action:'migrate_legacy',confirm:true,revision:legacyRevision});
   if(result.signedOut){leaveAccount('Migration completed. Sign in again to continue.');return;}
   await loadLegacy();
   byId('legacy-status').textContent='Migration completed';
  });
  legacySection.ontoggle=()=>{if(legacySection.open&&authenticated&&!busy)action(loadLegacy);};
 }
 const trustedList=byId('trusted-devices'),forgetBrowser=byId('forget-browser'),revokeTrusted=byId('revoke-all-trusted-devices');
 async function loadTrustedDevices(){
  const {devices}=await post('security/trusted-devices');
  trustedList.replaceChildren();
  forgetBrowser.disabled=!devices.some(device=>device.current);
  revokeTrusted.disabled=devices.length===0;
  if(!devices.length)append(trustedList,'p','No trusted browsers.');
  for(const device of devices){
   const row=append(trustedList,'article','');
   append(row,'strong',device.label+(device.current?' (this browser)':''));
   append(row,'p',device.browser+' · Device ID '+device.maskedId);
   for(const [label,time] of [['Registered',device.registeredAt],['Last active',device.lastActive],['Trust expires',device.expiresAt]])
    append(row,'p',label+' '+new Date(time*1000).toLocaleString());
   const input=append(append(row,'label','Device name'),'input','');
   input.maxLength=40;
   input.value=device.label;
   button(row,'Rename Device',()=>action(async()=>{
    await securityAction({action:'rename_trusted_device',id:device.id,label:input.value});
    await loadTrustedDevices();
    status('Trusted browser renamed.');
   }));
   button(row,'Revoke Device',()=>action(()=>revokeBrowser({action:'revoke_trusted_device',id:device.id})));
  }
 }
 async function revokeBrowser(request){
  const result=await securityAction(request);
  if(result.signedOut){leaveAccount('Browser trust revoked. Sign in again with a passkey.');return;}
  await loadTrustedDevices();
  status('Browser trust revoked.');
 }
 if(trustedList){
  byId('load-trusted-devices').onclick=()=>action(loadTrustedDevices);
  forgetBrowser.onclick=()=>action(()=>revokeBrowser({action:'forget_this_browser'}));
  revokeTrusted.onclick=()=>action(()=>revokeBrowser({action:'revoke_all_trusted_devices'}));
 }
 async function loadPasskeys(){
  const {passkeys}=await post('security/passkeys');
  const list=byId('registered-passkeys');
  list.replaceChildren();
  for(const key of passkeys){
   const row=append(list,'article','');
   append(row,'strong',key.label);
   append(row,'p','Added '+new Date(key.createdAt*1000).toLocaleString());
   if(key.lastUsedAt)append(row,'p','Last used '+new Date(key.lastUsedAt*1000).toLocaleString());
   const label=append(row,'label','Passkey label');
   const input=append(label,'input','');
   input.value=key.label;input.maxLength=40;
   button(row,'Rename passkey',()=>action(async()=>{
    await securityAction({action:'rename_passkey',id:key.id,label:input.value});
    await loadPasskeys();status('Passkey renamed.');
   }));
   if(passkeys.length>1)button(row,'Remove passkey',()=>action(async()=>{
    await securityAction({action:'remove_passkey',id:key.id});
    await loadPasskeys();status('Passkey removed.');
   }));
  }
 }
 const refreshPasskeys=byId('load-passkeys'),rotateRecovery=byId('rotate-recovery'),signOutAll=byId('sign-out-all'),deleteForm=byId('delete-account-form'),cancelAccountDeletion=byId('cancel-deletion');
 if(refreshPasskeys)refreshPasskeys.onclick=()=>action(async()=>{await loadPasskeys();status('Passkeys refreshed.');});
 if(rotateRecovery)rotateRecovery.onclick=()=>action(async()=>{
  const result=await securityAction({action:'rotate_recovery'});
  displayRecoveryCodes(result.recoveryCodes);status('New recovery codes generated.');
 });
 if(signOutAll)signOutAll.onclick=()=>action(async()=>{
  await securityAction({action:'sign_out_all'});leaveAccount('Signed out of all devices.');
 });
 if(deleteForm)deleteForm.onsubmit=event=>{
  event.preventDefault();
  const confirmation=new FormData(deleteForm).get('confirmation');
  if(confirmation!=='DELETE')return;
  void action(async()=>{
   const result=await securityAction({action:'delete_account',confirmation});
   deleteForm.reset();
   leaveAccount('Account scheduled for deletion on '+new Date(result.deleteAfter*1000).toLocaleString()+'.');
  });
 };
 if(cancelAccountDeletion)cancelAccountDeletion.onclick=()=>action(async()=>{
  checkPasskey();
  if(!cancellationOptions)throw new Error('Sign in again to restart cancellation.');
  const credential=await navigator.credentials.get({publicKey:authenticationOptions(cancellationOptions)});
  if(!credential)throw new Error('Passkey verification was cancelled.');
  cancellationOptions=null;
  try{await post('passkey/security/cancel',{response:credentialJSON(credential)});}
  catch(error){show('login');throw error;}
  show('login');
  status('Deletion cancelled. Sign in again and generate new recovery codes.');
 });
 async function loadSessions(){
  const {current,sessions}=await post('security/sessions');
  const panel=byId('active-sessions');
  panel.replaceChildren();
  for(const session of sessions){
   const row=append(panel,'article','');
   const title=session.scope==='loader'?'ExperienceSettings Loader':'Website';
   append(row,'strong',session.id===current?'Website (this browser)':title);
   append(row,'p','Expires '+new Date(session.expiresAt*1000).toLocaleString());
   if(session.id!==current)button(row,'Revoke session',()=>action(async()=>{
    await stepUp({action:'revoke_session',id:session.id});
    await loadSessions();
    status('Session revoked.');
   }));
  }
 }
 async function loadModeration(countOnly=false){
  if(!authenticated||accountModeration.hidden)return;
  const read=++moderationRead;
  const current=()=>authenticated&&read===moderationRead&&!accountModeration.hidden;
  let data;
  try{
   data=await post('moderation/queue',countOnly?{countOnly:true}:{});
   if(!Number.isSafeInteger(data.total)||data.total<0||(!countOnly&&!Array.isArray(data.cases)))throw new Error('Review queue unavailable.');
  }catch(error){
   if(current()){
    moderationPending=0;
    syncQueueBadges();
    byId('review-queue').replaceChildren();
    byId('active-users').textContent='';
   }
   throw error;
  }
  if(!current())return;
  moderationPending=data.total;
  syncQueueBadges();
  if(countOnly)return;
  const {cases,activeUsers}=data;
  const queue=byId('review-queue');
  queue.replaceChildren();
  byId('active-users').textContent=Number.isSafeInteger(activeUsers)?'Active Users '+activeUsers:'';
  if(!cases.length)append(queue,'p','No cases under review.');
  for(const item of cases){
   const card=caseCard(queue,{...item,status:'reviewing'},item.topic||(item.appeal?'Appeal':'Feedback'));
   if(item.arcId)append(card,'p','ArcID '+item.arcId);
   if(item.appeal)append(card,'p',item.appeal);
   const label=append(card,'label','Moderator message');
   const message=append(label,'textarea','');
   message.maxLength=2000;
   for(const [decision,label] of [['approved','Approve'],['denied','Deny']]){
    button(card,label,()=>action(async()=>{
     await stepUp({action:'review_case',caseId:item.id,decision,message:message.value});
     await loadModeration();
     status('Review saved.');
    }));
   }
  }
 }
 byId('profile-color').oninput=()=>{
  const color=byId('profile-color').value;
  if(/^#[0-9a-f]{6}$/i.test(color)&&byId('profile-banner').style)
   byId('profile-banner').style.backgroundColor=color;
 };
 byId('preview-profile').onclick=()=>action(async()=>{
  const form=new FormData(byId('profile-form'));
  const data=await post('profile/preview',{image:field(form,'image')||null,banner:field(form,'banner')||null});
  previewImage('avatar-image',data.imageThumbnail);
  previewImage('banner-image',data.bannerThumbnail);
  status('Image preview. Save profile to apply.');
 });
 byId('profile-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   const form=new FormData(e.currentTarget);
   await post('profile',{nickname:field(form,'nickname'),image:field(form,'image')||null,
    banner:field(form,'banner')||null,color:field(form,'color')});
   const data=await post('session');
   account(data.account,data,true);
   status('Profile saved.');
  });
 };
 function clearLeaderboardDraft(){
  clearProfileReview();
  const preview=byId('leaderboard-card-preview');
  if(!preview)return;
  preview.textContent='';
  for(const id of ['leaderboard-listed','leaderboard-badges']){
   const input=byId(id);if(input)input.checked=false;
  }
 }
 async function loadLeaderboardDraft(change={}){
  if(!authenticated||!accountId)return;
  const owner=accountId,generation=achievementGeneration;
  const data=await post('leaderboard/visibility',change);
  if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
  const preview=byId('leaderboard-card-preview');
  if(!preview)return;
  preview.textContent='';
  const v=data.visibility;
  if(!v||typeof v.listed!=='boolean'||typeof v.appearance!=='boolean'||typeof v.badges!=='boolean')throw new Error('Visibility draft unavailable.');
  byId('leaderboard-listed').checked=v.listed;
  byId('leaderboard-badges').checked=v.badges;
  if(!data.preview){append(preview,'p','Private profile. No card will be shared.');return;}
  const p=data.preview;
  renderProfileCard(preview,p,async full=>{
   append(full,'strong','Bio');
   if(!byId('profile-bio')){append(full,'p','Bio is not available in this QA version.');return;}
   const result=await post('profile/bio');
   if(!full.hidden&&full.isConnected)append(full,'p',result.bio||'No Bio.');
  });
  const note=append(preview,'p','Draft preview only. No ranking or public sharing.');note.className='small';
 }
 function renderProfileCard(preview,p,loadProfile){
  if(typeof p.nickname!=='string')throw new Error('Card data unavailable.');
  const owner=accountId,generation=achievementGeneration;
  const card=append(preview,'article','');
  card.className='compact-profile-card';
  const color=/^#[0-9a-f]{6}$/i.test(p.bannerColor||'')?p.bannerColor:'#003264';
  const channels=color.slice(1).match(/../g).map(x=>parseInt(x,16)/255);
  const linear=x=>x<=0.04045?x/12.92:((x+0.055)/1.055)**2.4;
  const light=channels.map(linear).reduce((sum,x,i)=>sum+x*[0.2126,0.7152,0.0722][i],0)>0.179;
  card.style.backgroundColor=color;
  card.style.color=light?'#000000':'#ffffff';
  const banner=append(card,'div','');banner.className='compact-banner';
  const avatar=append(card,'div','');avatar.className='compact-avatar';
  avatar.style.borderColor=color;
  const initial=append(avatar,'span',Array.from(p.nickname)[0]?.toUpperCase()||'?');
  function showThumbnail(parent,url,fallback,alt){
   if(typeof url!=='string'||url.length>400||!/^https:\/\/[a-z0-9-]+\.rbxcdn\.com\//i.test(url))return;
   const img=append(parent,'img','');
   img.alt=alt;img.hidden=true;img.referrerPolicy='no-referrer';
   img.onload=()=>{img.hidden=false;if(fallback)fallback.hidden=true;};
   img.onerror=()=>{img.remove();if(fallback)fallback.hidden=false;};
   img.src=url;
  }
  showThumbnail(banner,p.bannerThumbnail,null,'Profile banner');
  showThumbnail(avatar,p.imageThumbnail,initial,'Profile avatar');
  const name=append(card,'strong',p.nickname);name.className='compact-name';
  const view=append(card,'button','View Profile');view.type='button';view.className='secondary compact-view';
  const full=append(card,'div','');full.className='full-profile-details';full.hidden=true;
  view.onclick=async()=>{
   if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
   full.hidden=!full.hidden;card.classList.toggle('expanded-profile',!full.hidden);
   view.textContent=full.hidden?'View Profile':'Close Profile';
   full.textContent='';
   if(full.hidden)return;
   view.disabled=true;
   try{
    await loadProfile(full);
   }catch{if(full.isConnected)append(full,'p','Profile unavailable.');}
   finally{view.disabled=false;}
  };
  if(Array.isArray(p.achievements)&&p.achievements.length){
   const badges=append(card,'details','');badges.className='compact-badges';
   append(badges,'summary','Achievements');
   for(const award of p.achievements.slice(0,15)){
    if(typeof award.label==='string'&&typeof award.category==='string')append(badges,'p',award.category+' · '+award.label);
   }
  }
 }
 const visibilityForm=byId('leaderboard-visibility-form');
 if(visibilityForm)visibilityForm.onsubmit=e=>{
  e.preventDefault();action(async()=>{
   await loadLeaderboardDraft({listed:byId('leaderboard-listed').checked,
    badges:byId('leaderboard-badges').checked});
   clearAccountLeaderboard();
   await refreshProfileWorkflow();
   status('Visibility draft saved.');
  });
 };
 const loadVisibility=byId('load-leaderboard-visibility');
 if(loadVisibility)loadVisibility.onclick=()=>action(async()=>{
  await loadLeaderboardDraft();status('Visibility draft refreshed.');
 });
 function clearAccountLeaderboard(){
  const list=byId('account-leaderboard-list'),label=byId('account-sharing-status'),consent=byId('account-sharing-consent');
  if(list)list.textContent='';
  if(label)label.textContent='Refresh Account Leaderboard to check sharing.';
  if(consent){
   consent.checked=false;
   byId('account-sharing-form').hidden=true;
   byId('account-unshare').hidden=true;
  }
 }
 function renderSharingStatus(sharing){
  byId('account-sharing-status').textContent=sharing.shared?'Your approved profile is shared with STAGING testers.':
   sharing.eligible?'Your approved profile is private. You can share it now.':'Only an approved profile can be shared.';
  byId('account-sharing-form').hidden=!sharing.eligible||sharing.shared;
  byId('account-unshare').hidden=!sharing.shared;
 }
 async function refreshProfileWorkflow(){
  const owner=accountId,generation=achievementGeneration;
  const current=()=>authenticated&&owner===accountId&&generation===achievementGeneration;
  if(byId('profile-review-status'))await loadProfileReview().catch(error=>{
   if(current())byId('profile-review-status').textContent=error.message;
  });
  const status=byId('account-sharing-status');
  if(!status||!current()||byId('account-leaderboard').hidden)return;
  try{
   const sharing=await post('leaderboard/account/sharing');
   if(current())renderSharingStatus(sharing);
  }catch(error){
   if(current())status.textContent=error.message;
  }
 }
 const reportLabels={personal_information:'Personal information',inappropriate_content:'Inappropriate content',other:'Other'};
 async function loadAccountLeaderboard(change={}){
  const list=byId('account-leaderboard-list');
  if(!authenticated||!accountId||!list)return;
  const owner=accountId,generation=achievementGeneration;
  const [sharing,response]=change.action?[
   await post('leaderboard/account/sharing',change),await post('leaderboard/account/list'),
  ]:await Promise.all([post('leaderboard/account/sharing'),post('leaderboard/account/list')]);
  if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
  clearAccountLeaderboard();
  renderSharingStatus(sharing);
  if(!Array.isArray(response.profiles)||response.profiles.length>30)throw new Error('Account Leaderboard unavailable.');
  if(!response.profiles.length)append(list,'p','No shared profiles.');
  for(const p of response.profiles)renderProfileCard(list,p,async full=>{
   const {profile}=await post('leaderboard/account/profile',{profileKey:p.profileKey});
   if(!full.isConnected||full.hidden||owner!==accountId||generation!==achievementGeneration)return;
   append(full,'strong','Bio');
   append(full,'p',profile.bio||'No Bio.');
   if(!profile.canReport)return;
   const reason=append(full,'select','');
   reason.setAttribute('aria-label','Report reason');
   append(reason,'option','Select a reason').value='';
   for(const [value,label] of Object.entries(reportLabels))append(reason,'option',label).value=value;
   button(full,'Report Profile',()=>action(async()=>{
    if(!Object.hasOwn(reportLabels,reason.value)){status('Select a reason for the report.');return;}
    await post('leaderboard/account/report',{profileKey:p.profileKey,reason:reason.value});
    await loadAccountLeaderboard();
    status('Profile reported and hidden from your list.');
   }));
  });
 }
 const sharingForm=byId('account-sharing-form');
 if(sharingForm)sharingForm.onsubmit=e=>{e.preventDefault();action(async()=>{
  if(byId('account-sharing-consent').checked)await loadAccountLeaderboard({action:'share'});
 });};
 const unshare=byId('account-unshare');
 if(unshare)unshare.onclick=()=>action(()=>loadAccountLeaderboard({action:'unshare'}));
 const refreshAccounts=byId('account-leaderboard-refresh');
 if(refreshAccounts)refreshAccounts.onclick=()=>action(()=>loadAccountLeaderboard());
 function clearBioDraft(){
  clearProfileReview();
  const input=byId('profile-bio'),count=byId('profile-bio-count');
  if(input)input.value='';
  if(count)count.textContent='0/200';
 }
 const bioInput=byId('profile-bio');
 function updateBioCount(){if(bioInput&&byId('profile-bio-count'))byId('profile-bio-count').textContent=Array.from(bioInput.value||'').length+'/200';}
 async function loadBioDraft(change={}){
  if(!authenticated||!accountId||!bioInput)return;
  const owner=accountId,generation=achievementGeneration;
  const result=await post('profile/bio',change);
  if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
  if(typeof result.bio!=='string')throw new Error('Bio unavailable.');
  bioInput.value=result.bio;updateBioCount();
 }
 if(bioInput)bioInput.oninput=updateBioCount;
 const bioForm=byId('profile-bio-form');
 if(bioForm)bioForm.onsubmit=e=>{e.preventDefault();action(async()=>{
  await loadBioDraft({bio:bioInput.value});clearLeaderboardDraft();clearAccountLeaderboard();status('Bio draft saved.');
 });};
 const refreshBio=byId('refresh-profile-bio');
 if(refreshBio)refreshBio.onclick=()=>action(async()=>{await loadBioDraft();status('Bio draft refreshed.');});
 function clearProfileReview(){
  const label=byId('profile-review-status'),consent=byId('profile-review-consent');
  if(label)label.textContent='Refresh to check status.';
  if(consent){
   consent.checked=false;
   byId('profile-review-form').hidden=true;
   byId('profile-review-withdraw').hidden=true;
  }
 }
 async function loadProfileReview(body={}){
  if(!authenticated||!accountId||!byId('profile-review-status'))return;
  const owner=accountId,generation=achievementGeneration;
  const result=await post('profile/review',body);
  if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
  const labels={not_submitted:'Not submitted. Save your draft before requesting review.',pending:'Pending review. You can withdraw this request.',approved:'Approved. Open Account Leaderboard to share your profile.',denied:'Review denied. Withdraw this result before submitting a new request.'};
  if(!Object.hasOwn(labels,result.state)||typeof result.eligible!=='boolean')throw new Error('Profile review unavailable.');
  byId('profile-review-status').textContent=result.eligible?labels[result.state]:'Save Join Leaderboard in Leaderboard visibility draft to request review.';
  byId('profile-review-form').hidden=!result.eligible||result.state!=='not_submitted';
  const withdraw=byId('profile-review-withdraw');
  withdraw.hidden=!result.eligible||result.state==='not_submitted';
  withdraw.textContent=result.state==='pending'?'Withdraw request':'Withdraw review';
  byId('profile-review-consent').checked=false;
 }
 const reviewForm=byId('profile-review-form');
 if(reviewForm)reviewForm.onsubmit=e=>{e.preventDefault();action(async()=>{
  if(!byId('profile-review-consent').checked)return;
  await loadProfileReview({action:'submit',consent:true});status('Profile review requested.');
 });};
 const reviewRefresh=byId('profile-review-refresh');
 if(reviewRefresh)reviewRefresh.onclick=()=>action(async()=>{await loadProfileReview();status('Profile review refreshed.');});
 const reviewWithdraw=byId('profile-review-withdraw');
 if(reviewWithdraw)reviewWithdraw.onclick=()=>action(async()=>{await loadProfileReview({action:'withdraw'});clearAccountLeaderboard();status('Profile review withdrawn.');});
 async function loadProfileModeration(countOnly=false){
  const queue=byId('moderator-profile-queue');
  if(!queue||!authenticated||profileModeration.hidden)return;
  const owner=accountId,generation=achievementGeneration,read=++profileQueueRead;
  const current=()=>authenticated&&owner===accountId&&generation===achievementGeneration&&read===profileQueueRead&&!profileModeration.hidden;
  let result;
  try{
   result=await post('moderation/profile-queue',countOnly?{countOnly:true}:{});
   if(!Number.isSafeInteger(result.total)||result.total<0||
    (!countOnly&&(!Array.isArray(result.profiles)||result.profiles.length>30||result.profiles.length>result.total)))throw new Error('Profile queue unavailable.');
  }catch(error){
   if(current()){profilePending=0;syncQueueBadges();queue.replaceChildren();}
   throw error;
  }
  if(!current())return;
  profilePending=result.total;
  syncQueueBadges();
  if(countOnly)return;
  queue.replaceChildren();
  if(!result.profiles.length)append(queue,'p','No pending profile reviews.');
  for(const item of result.profiles){
   const card=append(queue,'article','');
   append(card,'strong',item.nickname);
   if(item.reportFence)append(card,'p','Reported: '+item.reportReasons.map(reason=>reportLabels[reason]||'Other').join(', '));
   append(card,'p',item.bio||'No Bio.');
   append(card,'p','Banner color: '+(item.bannerColor||'Default'));
   for(const [kind,url,id] of [['Avatar',item.imageThumbnail,item.image],['Banner',item.bannerThumbnail,item.banner]]){
    append(card,'p',kind+(id?' · Asset '+id:' · Default'));
    if(typeof url==='string'&&/^https:\/\/[a-z0-9-]+\.rbxcdn\.com\//i.test(url)){
     const img=append(card,'img','');img.alt=kind;img.width=120;img.referrerPolicy='no-referrer';img.src=url;
    }else if(id)append(card,'p','Image unavailable for review.');
   }
   for(const [decision,label] of [['approved','Approve profile'],['denied','Deny profile']]){
    button(card,label,()=>action(async()=>{
     await stepUp({action:'review_profile',requestId:item.requestId,decision,...(item.reportFence?{reportFence:item.reportFence}:{})},'passkey/profile-review');
     await loadProfileModeration();status(item.reportFence?'Report decision saved.':'Profile review saved.');
    }));
   }
  }
 }
 const loadProfileQueue=byId('load-profile-review-queue');
 if(loadProfileQueue)loadProfileQueue.onclick=()=>action(async()=>{await loadProfileModeration();status('Profile queue refreshed.');});
 // Lucide 0.468.0 (ISC, see LICENSE-LUCIDE.txt). Static SVG geometry only.
 const achievementIconPaths=Object.freeze({"circle-check":[["circle",{"cx":"12","cy":"12","r":"10"}],["path",{"d":"m9 12 2 2 4-4"}]],"circle":[["circle",{"cx":"12","cy":"12","r":"10"}]],"lock-keyhole":[["circle",{"cx":"12","cy":"16","r":"1"}],["rect",{"x":"3","y":"10","width":"18","height":"12","rx":"2"}],["path",{"d":"M7 10V7a5 5 0 0 1 10 0v3"}]],"flame":[["path",{"d":"M8.5 14.5A2.5 2.5 0 0 0 11 12c0-1.38-.5-2-1-3-1.072-2.143-.224-4.054 2-6 .5 2.5 2 4.9 4 6.5 2 1.6 3 3.5 3 5.5a7 7 0 1 1-14 0c0-1.153.433-2.294 1-3a2.5 2.5 0 0 0 2.5 2.5z"}]],"clock":[["circle",{"cx":"12","cy":"12","r":"10"}],["polyline",{"points":"12 6 12 12 16 14"}]],"message-square":[["path",{"d":"M21 15a2 2 0 0 1-2 2H7l-4 4V5a2 2 0 0 1 2-2h14a2 2 0 0 1 2 2z"}]],"award":[["path",{"d":"m15.477 12.89 1.515 8.526a.5.5 0 0 1-.81.47l-3.58-2.687a1 1 0 0 0-1.197 0l-3.586 2.686a.5.5 0 0 1-.81-.469l1.514-8.526"}],["circle",{"cx":"12","cy":"8","r":"6"}]]});
 function achievementIcon(parent,name,className){
  const ns='http://www.w3.org/2000/svg';
  const svg=document.createElementNS(ns,'svg');
  for(const [key,value] of Object.entries({class:className,'aria-hidden':'true',focusable:'false','data-lucide':name,viewBox:'0 0 24 24',fill:'none',stroke:'currentColor','stroke-width':'2','stroke-linecap':'round','stroke-linejoin':'round'}))svg.setAttribute(key,value);
  for(const [tag,attrs] of achievementIconPaths[name]){
   const node=document.createElementNS(ns,tag);
   for(const [key,value] of Object.entries(attrs))node.setAttribute(key,value);
   svg.appendChild(node);
  }
  parent.appendChild(svg);
 }
 const achievementCategoryIcons=Object.freeze({'Daily Streak':'flame','Usage Time':'clock','Feedback':'message-square','Special':'award'});
 const loadAchievementsButton=byId('load-achievements');
 function clearAchievements(){
  const list=byId('achievement-list'),toggle=byId('achievement-activity-opt-in');
  if(list)list.textContent='';
  if(toggle){
   toggle.checked=false;
   toggle.disabled=true;
   byId('save-achievement-activity').disabled=true;
  }
 }
 async function loadAchievements(){
  if(!authenticated||!accountId)return;
  const generation=achievementGeneration,owner=accountId;
  const list=byId('achievement-list');
  const data=await post('achievements');
  const toggle=byId('achievement-activity-opt-in');
  const activity=toggle?await post('achievements/activity'):null;
  if(!authenticated||owner!==accountId||generation!==achievementGeneration)return;
  if(!Array.isArray(data.achievements)||!Array.isArray(data.catalog)||data.catalog.length<14||data.catalog.length>15)
   throw new Error('Achievement data is unavailable.');
  list.replaceChildren();
  const earned=new Set(data.achievements.map(a=>a.id));
  for(const award of data.catalog){
   if(typeof award.label!=='string'||typeof award.category!=='string'||
    (award.id==='special_legacy_account'?typeof award.description!=='string':!Number.isSafeInteger(award.threshold)))continue;
   const row=append(list,'details','');
   row.className='achievement-row';
   const state=earned.has(award.id)?'earned':award.available?'not-earned':'unavailable';
   const stateLabel=state==='earned'?'Earned':state==='not-earned'?'Not earned':'Unavailable in this QA';
   row.dataset.achievementState=state;
   const summary=append(row,'summary','');
   summary.className='achievement-summary';
   const indicator=append(summary,'span','');
   indicator.className='achievement-indicator';
   indicator.title=stateLabel;
   achievementIcon(indicator,state==='earned'?'circle-check':state==='not-earned'?'circle':'lock-keyhole','achievement-state-icon');
   const spokenState=append(indicator,'span',stateLabel);
   spokenState.className='achievement-sr-only';
   achievementIcon(summary,Object.hasOwn(achievementCategoryIcons,award.category)?achievementCategoryIcons[award.category]:'award','achievement-category-icon');
   const text=append(summary,'span','');
   text.className='achievement-title';
   append(text,'strong',award.label);
   append(text,'small',award.category);
   const statusLine=append(row,'p',stateLabel);
   statusLine.className='achievement-status-text';
   const threshold=award.id==='special_legacy_account'?award.description:
    award.category==='Daily Streak'?award.threshold+' consecutive day'+(award.threshold===1?'':'s'):
    award.category==='Usage Time'?award.threshold/3600+' accumulated hour'+(award.threshold===3600?'':'s'):
    award.id==='feedback_first_sent'?'Submit your first Feedback':'Have 5 Feedback entries approved';
   append(row,'p',threshold);
  }
  if(toggle&&typeof activity?.trackActivity==='boolean'){
   toggle.checked=activity.trackActivity;
   toggle.disabled=false;
   byId('save-achievement-activity').disabled=false;
  }
 }
 if(loadAchievementsButton)loadAchievementsButton.onclick=()=>action(async()=>{
  await loadAchievements();
  status('Achievements refreshed.');
 });
 const activityForm=byId('achievement-activity-form');
 if(activityForm)activityForm.onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   await post('achievements/activity',{trackActivity:byId('achievement-activity-opt-in').checked});
   await loadAchievements();
   status('Activity setting saved.');
  });
 };
 byId('load-cases').onclick=()=>action(async()=>{await loadCases();status('Cases refreshed.')});
 byId('load-sessions').onclick=()=>action(async()=>{await loadSessions();status('Sessions refreshed.')});
 byId('load-moderation').onclick=()=>action(async()=>{await loadModeration();status('Review queue refreshed.')});
 byId('cancel-feedback-edit').onclick=resetFeedback;
 byId('feedback-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   const form=new FormData(e.currentTarget);
   const input={topic:field(form,'topic'),description:field(form,'description')};
   if(editId)await post('feedback/manage',{...input,action:'edit',id:editId});
   else await post('feedback',input);
   const edited=Boolean(editId);
   resetFeedback();
   await loadCases();
   status(edited?'Feedback updated.':'Feedback submitted for review.');
  });
 };
 byId('moderation-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   const form=e.currentTarget,data=new FormData(form);
   await stepUp({action:'set_status',target:field(data,'target'),status:field(data,'status'),
    reason:field(data,'reason'),message:field(data,'message')});
   form.reset();
   await loadModeration();
   status('Account status updated.');
  });
 };
 byId('tab-home').onclick=()=>{status('');show('home')};
 byId('tab-login').onclick=()=>{status('');show('login')};
 byId('tab-account').onclick=()=>{status('');if(authenticated)show('account')};
 window.addEventListener('popstate',()=>{
  const page=window.location.pathname,hash=window.location.hash;
  if(page==='/myaccount')show(authenticated?'account':'login',true);
  else if(page==='/signin')show(hash==='#register'?'register':
   hash==='#recover'?'recover':'login',true);
  else show('home',true);
 });
 byId('tab-register').onclick=()=>{status('');show('register')};
 byId('tab-recovery').onclick=()=>{status('');show('recover')};
 const rememberBrowser=byId('remember-browser'),restoreBrowser=byId('restore-browser');
 if(rememberBrowser)rememberBrowser.checked=false;
 if(restoreBrowser)restoreBrowser.onclick=()=>action(async()=>{
  await post('trusted-browser/restore');
  const data=await post('session');
  account(data.account,data);
  status('Website session restored. Loader pairing still requires passkey sign-in.');
 });
 byId('passkey-login').onclick=()=>action(async()=>{
  const remember=rememberBrowser?.checked===true;
  if(rememberBrowser)rememberBrowser.checked=false;
  checkPasskey();
  const {options}=await post('passkey/login/options');
  const credential=await navigator.credentials.get({publicKey:authenticationOptions(options)});
  if(!credential)throw new Error('No passkey was selected.');
  const data=await post('passkey/login/verify',{response:credentialJSON(credential),
   ...(rememberBrowser?{rememberBrowser:remember}:{})});
  if(data.deletion&&byId('pending-deletion')){
   leaveAccount('');
   cancellationOptions=data.options;
   const {scheduledAt,deleteAfter}=data.deletion;
   byId('deletion-date').textContent='Scheduled on '+new Date(scheduledAt*1000).toLocaleString()+
    '. Deletion deadline '+new Date(deleteAfter*1000).toLocaleString()+'.';
   const days=Math.max(0,Math.ceil((deleteAfter-Date.now()/1000)/86400));
   byId('deletion-days').textContent=days+' day'+(days===1?'':'s')+' remaining';
   show('deletion');return;
  }
  account(data.account,data);
  status(remember?(data.browserRemembered?'Signed in. This browser is remembered.':'Signed in. This browser could not be remembered.'):
   'Signed in using a passkey.');
 });
 byId('register-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   checkPasskey();
   const form=byId('register-form'),data=new FormData(form);
   const username=(data.get('username')||'').toString().trim();
   const {options}=await post('passkey/register/options',{
    username,presence:data.get('presence')==='on',
    turnstile:(data.get('cf-turnstile-response')||'').toString(),
   });
   const credential=await navigator.credentials.create({publicKey:registrationOptions(options)});
   if(!credential)throw new Error('Passkey registration was cancelled.');
   const created=await post('passkey/register/verify',{response:credentialJSON(credential)});
   form.reset();
   globalThis.turnstile?.reset();
   account(created.account);
   displayRecoveryCodes(created.recoveryCodes);
   status('Passkey registered. Save your recovery codes before leaving this page.');
  });
 };
 byId('recovery-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   checkPasskey();
   const form=byId('recovery-form'),data=new FormData(form);
   const {options}=await post('passkey/recovery/options',{
    username:(data.get('username')||'').toString().trim(),
    code:(data.get('code')||'').toString().trim().toLowerCase(),
    presence:data.get('presence')==='on',
    turnstile:(data.get('cf-turnstile-response')||'').toString(),
   });
   const credential=await navigator.credentials.create({publicKey:registrationOptions(options)});
   if(!credential)throw new Error('Recovery was cancelled.');
   const restored=await post('passkey/recovery/verify',{response:credentialJSON(credential)});
   form.reset();
   globalThis.turnstile?.reset();
   account(restored.account,restored);
   displayRecoveryCodes(restored.recoveryCodes);
   status('Account recovered. Previous passkeys and sessions were revoked. Save the new recovery codes.');
  });
 };
 byId('add-backup-passkey').onclick=()=>action(async()=>{
  checkPasskey();
  const {options}=await post('passkey/backup/options');
  const current=await navigator.credentials.get({publicKey:authenticationOptions(options)});
  if(!current)throw new Error('Reauthentication with your current passkey was cancelled.');
  const enrolment=await post('passkey/backup/verify-current',{response:credentialJSON(current)});
  let backup;
  try{
   backup=await navigator.credentials.create({publicKey:registrationOptions(enrolment.options)});
  }catch(error){
   throw backupCreationError(error);
  }
  if(!backup)throw new Error('Backup passkey creation was cancelled.');
  await post('passkey/backup/verify',{response:credentialJSON(backup)});
  status('Backup passkey added. Your original passkey is still valid. Keep both safe.');
 });
 byId('pair-form').onsubmit=e=>{
  e.preventDefault();
  action(async()=>{
   const form=byId('pair-form'),data=new FormData(form);
   await post('pair/approve',{
    code:(data.get('code')||'').toString().trim().toUpperCase(),
    confirm:data.get('confirm')==='on',
   });
   form.reset();
   status('Pairing approved. Return to ESLogin in Roblox.');
  });
 };
 function leaveAccount(message){
  hideRecoveryCodes();
  status(message);
  authenticated=false;
  accountId=null;
  cancellationOptions=null;
  achievementGeneration++;
  clearAchievements();
  clearBioDraft();
  clearLeaderboardDraft();
  clearAccountLeaderboard();
  resetFeedback();
  for(const id of ['active-sessions','feedback-history','violations','review-queue'])byId(id).replaceChildren();
  byId('registered-passkeys')?.replaceChildren();
  trustedList?.replaceChildren();
  clearLegacy();
  profileQueueRead++;
  profilePending=0;
  moderationRead++;
  moderationPending=0;
  byId('active-users').textContent='';
  clearVerification();
  if(forgetBrowser)forgetBrowser.disabled=true;
  if(revokeTrusted)revokeTrusted.disabled=true;
  for(const id of ['moderator-controls','moderation-form','violation-history'])byId(id).hidden=true;
  if(profileModeration){
   profileModeration.hidden=true;
   byId('moderator-profile-queue').replaceChildren();
  }
  for(const id of ['identity','arc-id'])byId(id).textContent='';
  byId('profile-form').reset();
  byId('pair-form').reset();
  for(const id of ['avatar-image','banner-image']){
   const image=byId(id);
   image.hidden=true;
   image.removeAttribute('src');
  }
  syncAccountNavigation();
  selectAccountView('overview');
  show('home');
 }
 byId('sign-out').onclick=()=>action(async()=>{
  await post('logout');
  leaveAccount('Signed out.');
 });
 // MyAccount displays only account data from a successful, scoped server session.
 // A direct /myaccount link without a session redirects to /signin (no client trust).
 post('session').then(data=>{
  account(data.account,data);
  if(legacySection&&legacyReturn==='#roblox-link-unavailable')status('Roblox verification was not completed. Check your account link.');
 }).catch(()=>{
  const pathname=window.location.pathname,hash=window.location.hash;
  if(pathname==='/signin')
   show(hash==='#register'?'register':hash==='#recover'?'recover':'login',true);
  else if(pathname==='/myaccount'){
   show('login',true);status('Sign in before opening MyAccount.');
  }else show('home',true);
 });
})();
