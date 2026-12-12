-- Deterministic local retrieval; each tick visits at most 40 messages.
local D=if script then require(script.Parent.MemoryData) else require("./MemoryData")
local History=if script then require(script.Parent.Parent.History.History) else require("../History/History")
local R={MAX_CANDIDATES=500,MAX_SCAN=2400,PER_CHAT=80,PER_TICK=40,MAX_JOBS=4,MAX_TOKENS=12,MAX_QUERY=1024,MAX_SCAN_BYTES=8*1024*1024,MAX_TICK_BYTES=256*1024,MAX_CACHE=20,MAX_TICKS=200}
local patterns={"do you remember what we discussed previously","do you remember what we chat before","what did we talk about last time","continue the project from our earlier conversation","what settings did i choose before","remember what we discussed","recall our","recall from","recall what we","what did we decide about","what did we choose for","remind me what we","remember what we","from our earlier conversation","from our previous chat","last time we","what did we discuss","จำได้ไหมว่าเราคุยอะไรกันก่อนหน้านี้","ครั้งก่อนเราทำอะไรไว้","จำได้ไหมว่า","จากแชทก่อน","ครั้งก่อน"}
local stop={what=true,did=true,we=true,you=true,the=true,our=true,from=true,about=true,previously=true,before=true,last=true,time=true,chat=true,conversation=true,earlier=true,remember=true,recall=true,continue=true,project=true,["do"]=true,i=true,choose=true,settings=false,["and"]=true,["in"]=true,["on"]=true,["to"]=true,["a"]=true,["of"]=true,["me"]=true,["talk"]=true,["discuss"]=true,["discussed"]=true}
function R.intent(text,chat,auto)
    if type(text)~="string" or utf8.len(text)==nil then return nil end
    local q=D.clip(text:lower(),1,R.MAX_QUERY)
    local explicit=false
    for _,p in ipairs(patterns) do
        if q:find(p,1,true) then
            explicit=true
            if p=="what settings did i choose before" then q="settings"
            else local a,b=q:find(p,1,true); q=q:sub(1,a-1).." "..q:sub(b+1) end
            break
        end
    end
    if not explicit and not auto then return nil end
    local dates={}
    for date in q:gmatch("%d%d%d%d%-%d%d%-%d%d") do if #dates<2 then table.insert(dates,date) end end
    q=q:gsub("%d%d%d%d%-%d%d%-%d%d"," ")
    local id=q:match("chat%-[1-9]%d*");local mid=tonumber(q:match("message%s+(%d+)"))
    q=q:gsub("chat%-[1-9]%d*"," "):gsub("message%s+%d+"," ")
    q=q:gsub("[%p%c]"," "):match("^%s*(.-)%s*$")
    local tokens,seen={},{}
    for t in q:gmatch("%S+") do
        if #tokens>=R.MAX_TOKENS then break end
        if #t>=2 and #t<=128 and not stop[t] and not seen[t] then seen[t]=true;table.insert(tokens,t) end
    end
    -- Broad recall remains broad; only use session topic for an explicit deictic request.
    if (q=="that topic" or q=="that project") then
        tokens={};seen={}
        local messages=type(chat)=="table" and type(chat.messages)=="table" and chat.messages or {}
        for i=#messages,math.max(1,#messages-5),-1 do
            local m=messages[i]
            if type(m)=="table" and m.role=="user" and D.safe(m.text,32768) then
                for t in m.text:lower():gmatch("%S+") do if #tokens< R.MAX_TOKENS and #t>=3 and #t<=128 and not stop[t] and not seen[t] then seen[t]=true;table.insert(tokens,t) end end
                break
            end
        end
    end
    if not explicit and #tokens==0 and not id then return nil end
    table.sort(dates)
    return {explicit=explicit,tokens=tokens,phrase=table.concat(tokens," "),id=id,mid=mid,from=dates[1],to=dates[2] or dates[1],broad=#tokens==0 and not id and not mid}
end
local function count(s,intent)
    local n,pos=0,nil
    if #intent.phrase>0 then local at=s:find(intent.phrase,1,true);if at then n+=12;pos=at end end
    for _,t in ipairs(intent.tokens) do local at=s:find(t,1,true);if at then n+=3;pos=pos or at end end
    return n,pos
end
local function dateOK(c,m,i)
    if not i.from then return true end
    for _,t in ipairs({m.createdAt or false,c.createdAt or false,c.lastMessageAt or false}) do
        if t then local s=History.date(t,function(value) return os.date("!%Y-%m-%d",value) end);if s>=i.from and s<=i.to then return true end end
    end
    return false
end
local function better(a,b)
    if a.score~=b.score then return a.score>b.score end
    if a.activity~=b.activity then return a.activity>b.activity end
    if a.chatId~=b.chatId then return a.chatId<b.chatId end
    return a.messageId>b.messageId
end
function R.new(state,dest,intent,max)
    return {state=state,dest=dest,intent=intent,max=math.clamp(max,1,D.MAX_REFS),candidates={},candidateIndex=1,
        phase="candidates",index=1,activeCandidates=0,scanned=0,scanBytes=0,ticks=0,best={},cache=0,peakCache=0,peakWork=0,peakBytes=0,partial=false}
end
local function candidateStep(j)
    local work=0
    while j.candidateIndex<=#j.state.order and work<R.PER_TICK and #j.candidates<R.MAX_CANDIDATES do
        local id=j.state.order[j.candidateIndex];j.candidateIndex+=1;work+=1
        local c=D.source(j.state,id)
        if c and id~=j.dest and (not j.intent.id or id==j.intent.id) then
            table.insert(j.candidates,{id=id,titleScore=count(c.title:lower(),j.intent),activity=c.activityOrder or 0,offset=0})
        end
    end
    j.peakWork=math.max(j.peakWork,work)
    if j.candidateIndex>#j.state.order or #j.candidates>=R.MAX_CANDIDATES then
        j.partial=j.candidateIndex<=#j.state.order
        table.sort(j.candidates,function(a,b)
            if a.titleScore~=b.titleScore then return a.titleScore>b.titleScore end
            if a.activity~=b.activity then return a.activity>b.activity end
            return a.id<b.id
        end)
        j.phase="messages";j.activeCandidates=#j.candidates
    end
end
local function cache(j,row)
    local previous=j.best[row.chatId]
    if previous and not better(row,previous) then return end
    for id,entry in pairs(j.best) do
        if id~=row.chatId and entry.text==row.text then
            if not better(row,entry) then return end
            j.best[id]=nil;j.cache-=1;break
        end
    end
    if j.best[row.chatId] then j.best[row.chatId]=row
    elseif j.cache<R.MAX_CACHE then
        j.best[row.chatId]=row;j.cache+=1;j.peakCache=math.max(j.peakCache,j.cache)
    else
        local worst
        for _,entry in pairs(j.best) do if not worst or better(worst,entry) then worst=entry end end
        if better(row,worst) then j.best[worst.chatId]=nil;j.best[row.chatId]=row end
    end
end
function R.step(j)
    j.ticks+=1
    if j.phase=="candidates" then candidateStep(j);return nil end
    local work,bytes=0,0
    local function nextCandidate()
        j.index=j.index%#j.candidates+1
    end
    while j.activeCandidates>0 and work<R.PER_TICK and j.scanned<R.MAX_SCAN and j.scanBytes<R.MAX_SCAN_BYTES do
        local candidate=j.candidates[j.index]
        local c=not candidate.done and D.source(j.state,candidate.id)
        local index=c and #c.messages-candidate.offset or 0
        if candidate.done then nextCandidate();work+=1
        elseif index<1 or candidate.offset>=R.PER_CHAT then
            if index>=1 and not (j.intent.id and j.intent.mid) then j.partial=true end
            candidate.done=true;j.activeCandidates-=1;nextCandidate();work+=1
        else
            local m=c.messages[index]
            -- Explicit stable message identity bypasses only the recency window, never authorization.
            if j.intent.mid and j.intent.id then
                m=D.message(j.state,c.id,j.intent.mid)
                if not m then candidate.done=true;j.activeCandidates-=1;nextCandidate();work+=1;continue end
            end
            if bytes+#m.text>R.MAX_TICK_BYTES then break end
            if j.scanBytes+#m.text>R.MAX_SCAN_BYTES then j.partial=true;j.byteLimit=true;break end
            bytes+=#m.text;j.scanBytes+=#m.text;candidate.offset+=1;j.scanned+=1;work+=1
            if (not j.intent.mid or j.intent.mid==m.id) and D.message(j.state,c.id,m.id) and dateOK(c,m,j.intent) then
                local score,pos=count(m.text:lower(),j.intent)
                score+=candidate.titleScore*2
                if j.intent.broad or score>0 or j.intent.id or j.intent.mid then
                    local excerpt,start,stopAt=D.clip(m.text,math.max(1,(pos or 1)-100),D.MAX_EXCERPT)
                    if D.safe(excerpt,D.MAX_EXCERPT) then
                        cache(j,{chatId=c.id,messageId=m.id,title=c.title,role=m.role,timestamp=m.createdAt,text=excerpt,start=start,stop=stopAt,score=score,activity=c.activityOrder or 0})
                    end
                end
            end
            -- Fair bounded sweep: at most four recent messages per candidate before rotating.
            if j.intent.mid and j.intent.id then candidate.done=true;j.activeCandidates-=1;nextCandidate()
            elseif candidate.offset%4==0 then nextCandidate() end
        end
    end
    j.peakWork=math.max(j.peakWork,work);j.peakBytes=math.max(j.peakBytes,bytes)
    if j.activeCandidates>0 and j.scanned<R.MAX_SCAN and j.scanBytes<R.MAX_SCAN_BYTES and not j.byteLimit and j.ticks<R.MAX_TICKS then return nil end
    j.partial=j.partial or j.activeCandidates>0
    local all={};for _,r in pairs(j.best) do table.insert(all,r) end;table.sort(all,better)
    local out,seen={},{}
    for _,r in ipairs(all) do if #out>=j.max then break end;if not seen[r.text] then seen[r.text]=true;table.insert(out,r) end end
    return out,{scanned=j.scanned,ticks=j.ticks,candidates=#j.candidates,partial=j.partial,peakPerTick=j.peakWork,peakBytesPerTick=j.peakBytes,scanBytes=j.scanBytes,peakCache=j.peakCache}
end
return R
