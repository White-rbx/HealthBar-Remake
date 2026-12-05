import { validateSpec, normalizeRows, createSession, requestUrl } from "./url-connection.mjs";

async function runTests(){
  const tests=[];const check=(name,ok)=>{tests.push({name,pass:!!ok});if(!ok)throw new Error(name);};
  const spec={provider:"github",operation:"listCommits",branch:"arcsen-chat-settings-qa"};
  const row={sha:"a".repeat(40),message:"Example title\nbody"};
  const controller=()=>{const signal={aborted:false};return {signal,abort(){signal.aborted=true;}};};
  const sessionFor=(fn)=>createSession(fn,controller);
  let calls=0;
  const session=sessionFor(async()=>{calls++;return {status:"ok",rows:[row]};});
  check("disabled by default",(await session.refresh(spec)).status==="denied"&&calls===0);
  session.setPermission(true);
  check("unknown provider rejected",(await session.refresh({...spec,provider:"unknown"})).status==="invalid"&&calls===0);
  check("raw URL rejected",(await session.refresh({...spec,url:"https://example.com"})).status==="invalid");
  check("unapproved branch rejected",(await session.refresh({...spec,branch:"private"})).status==="invalid");
  check("invalid pagination rejected",(await session.refresh({...spec,page:6})).status==="invalid");
  check("invalid page type rejected",validateSpec({...spec,page:"1"})===null);
  check("approved page accepted",validateSpec({...spec,page:5}).page===5);
  const result=await session.refresh(spec);
  check("validated data reaches state",result.status==="connected"&&result.rows.length===1&&calls===1);
  check("title trimmed",result.rows[0].title==="Example title");
  check("canonical link",result.rows[0].url==="https://github.com/White-rbx/HealthBar-Remake/commit/"+row.sha);
  result.rows[0].title="modified";
  check("snapshot isolated",session.snapshot().rows[0].title==="Example title");
  check("invalid SHA rejected",normalizeRows([{sha:"javascript:alert(1)",message:"bad"}]).length===0);
  check("row count bounded",normalizeRows(Array(20).fill(row)).length===10);
  check("title length bounded",Array.from(normalizeRows([{...row,message:"🐱".repeat(201)}])[0].title).length===200);
  session.setPermission(false);
  check("revoke clears data",session.snapshot().rows.length===0);
  let resolve,signal;
  const pending=sessionFor((_,s)=>{signal=s;return new Promise(r=>resolve=r);});
  pending.setPermission(true);const job=pending.refresh(spec);
  check("loading state",pending.snapshot().status==="loading");
  pending.setPermission(false);resolve({status:"ok",rows:[row]});
  check("revocation aborts transport",signal.aborted);
  check("stale result ignored",(await job).status==="cancelled"&&pending.snapshot().rows.length===0);
  pending.setPermission(true);const job2=pending.refresh(spec);pending.cancel();resolve({status:"ok",rows:[row]});
  check("cancel suppresses data",(await job2).status==="cancelled");
  let first,second,count=0;
  const race=sessionFor(()=>new Promise(r=>{if(++count===1)first=r;else second=r;}));
  race.setPermission(true);const one=race.refresh(spec),two=race.refresh({...spec,page:2});second({status:"ok",rows:[{...row,message:"new"}]});await two;first({status:"ok",rows:[row]});await one;
  check("newer request wins",race.snapshot().rows[0].title==="new");
  const limited=sessionFor(async()=>({status:"rate_limited"}));limited.setPermission(true);
  check("rate-limit state",(await limited.refresh(spec)).status==="rate_limited");
  const broken=sessionFor(async()=>{throw new Error("private detail");});broken.setPermission(true);
  check("sanitized error",(await broken.refresh(spec)).error==="CONNECTION_FAILED");
  const malformed=sessionFor(async()=>({status:"ok",rows:{}}));malformed.setPermission(true);
  check("malformed payload rejected",(await malformed.refresh(spec)).status==="error");
  check("fixed API URL",requestUrl(spec)==="https://api.github.com/repos/White-rbx/HealthBar-Remake/commits?sha=arcsen-chat-settings-qa&page=1&per_page=10");
  let rejected=false;try{requestUrl({...spec,url:"https://example.com"});}catch{rejected=true;}
  check("invalid operation rejected before URL construction",rejected);
  return tests;
}

const results=await runTests();
console.log(JSON.stringify(results,null,2));
console.log(`${results.length}/${results.length} PASS`);
