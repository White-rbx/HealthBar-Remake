function validateSpec(spec){
  if(!spec||typeof spec!=="object"||Array.isArray(spec))return null;
  if(Object.keys(spec).some(k=>!["provider","operation","branch","page"].includes(k)))return null;
  if(spec.provider!=="github"||spec.operation!=="listCommits")return null;
  if(!["arcsen-chat-settings-qa","loadstring"].includes(spec.branch))return null;
  const page=spec.page??1;
  if(!Number.isInteger(page)||page<1||page>5)return null;
  return {provider:"github",operation:"listCommits",branch:spec.branch,page};
}

function normalizeRows(raw){
  if(!Array.isArray(raw))throw new Error("invalid result");
  return raw.slice(0,10).flatMap(item=>{
    if(!item||typeof item.sha!=="string"||!/^[a-f0-9]{40}$/.test(item.sha)||typeof item.message!=="string")return [];
    return [{sha:item.sha,title:Array.from(item.message.split(/\r?\n/)[0]).slice(0,200).join(""),url:"https://github.com/White-rbx/HealthBar-Remake/commit/"+item.sha}];
  });
}

function createSession(transport,makeController=()=>new AbortController()){
  if(typeof transport!=="function")throw new TypeError("transport required");
  let allowed=false,generation=0,active=null,state={status:"idle",rows:[]};
  const snapshot=()=>({status:state.status,rows:state.rows.map(r=>({...r})),...(state.error?{error:state.error}:{})});
  const invalidate=()=>{generation++;if(active)active.abort();active=null;state={status:"idle",rows:[]};};
  return {
    setPermission(value){if(typeof value!=="boolean")throw new TypeError("boolean required");if(allowed!==value){invalidate();allowed=value;}return snapshot();},
    cancel(){invalidate();return snapshot();},
    snapshot,
    async refresh(spec){
      if(!allowed)return {status:"denied",rows:[]};
      const parsed=validateSpec(spec);
      if(!parsed)return {status:"invalid",rows:[]};
      invalidate();
      const id=generation,controller=makeController();
      active=controller;state={status:"loading",rows:[]};
      try{
        const result=await transport(parsed,controller.signal);
        if(id!==generation||!allowed)return {status:"cancelled",rows:[]};
        if(result?.status==="rate_limited")state={status:"rate_limited",rows:[]};
        else if(result?.status!=="ok")state={status:"error",rows:[],error:"CONNECTION_FAILED"};
        else state={status:"connected",rows:normalizeRows(result.rows)};
      }catch{
        if(id!==generation||!allowed)return {status:"cancelled",rows:[]};
        state={status:"error",rows:[],error:"CONNECTION_FAILED"};
      }finally{if(id===generation)active=null;}
      return snapshot();
    }
  };
}

function requestUrl(spec){
  const s=validateSpec(spec);
  if(!s)throw new Error("invalid operation");
  return "https://api.github.com/repos/White-rbx/HealthBar-Remake/commits?sha="+encodeURIComponent(s.branch)+"&page="+s.page+"&per_page=10";
}

async function githubTransport(spec,signal,fetchImpl=fetch){
  const url=requestUrl(spec);
  const timeoutController=new AbortController();
  const abort=()=>timeoutController.abort();
  signal?.addEventListener("abort",abort,{once:true});
  if(signal?.aborted)abort();
  const timer=setTimeout(abort,10000);
  try{
    const response=await fetchImpl(url,{method:"GET",headers:{Accept:"application/vnd.github+json","User-Agent":"Arcsen-URL-Prototype"},redirect:"error",credentials:"omit",signal:timeoutController.signal});
    if(response.status===429||(response.status===403&&response.headers.get("x-ratelimit-remaining")==="0"))return {status:"rate_limited"};
    if(!response.ok)return {status:"error"};
    if(!response.headers.get("content-type")?.includes("application/json"))throw new Error("unexpected content type");
    const reader=response.body?.getReader();
    if(!reader)throw new Error("missing response body");
    const chunks=[];let length=0;
    try{for(;;){const {done,value}=await reader.read();if(done)break;length+=value.byteLength;if(length>262144){await reader.cancel();throw new Error("response too large");}chunks.push(value);}}finally{reader.releaseLock();}
    const decoder=new TextDecoder("utf-8",{fatal:true});let body="";
    for(const chunk of chunks)body+=decoder.decode(chunk,{stream:true});
    body+=decoder.decode();
    const parsed=JSON.parse(body);
    if(!Array.isArray(parsed))throw new Error("invalid response");
    return {status:"ok",rows:parsed.slice(0,10).map(item=>({sha:item?.sha,message:item?.commit?.message}))};
  }finally{clearTimeout(timer);signal?.removeEventListener("abort",abort);}
}

export { validateSpec, normalizeRows, createSession, requestUrl, githubTransport };
