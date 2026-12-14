local function test(name,fn) fn(); print("PASS "..name) end
local function user(text) return {role="user",text=text} end
local function assistant(text) return {role="assistant",text=text} end
local function compose(m) return m.text end
test("first turn remains new despite independent memory summary",function()
    local chat={Messages={user("Hello")},GlobalMemory="Other conversation"}
    local outbound,_,_,state=w.context(chat,1,compose)
    assert(#outbound==1 and state=="new")
    assert(w.continuityHint(state):find("Greet naturally",1,true))
end)
test("existing history is recognized without repeating user identity",function()
    local chat={Messages={user("Earlier question"),assistant("Earlier answer"),user("Continue")}}
    local outbound,_,_,state=w.context(chat,3,compose)
    assert(#outbound==3 and state=="existing")
    assert(w.continuityHint(state):find("without repeated greetings",1,true))
    assert(w.continuityHint(state):find("explicit greeting",1,true))
end)
test("omitted prior turn still signals continuity before trimming",function()
    local chat={ContextBudget="16 KB",Messages={user(string.rep("x",18000)),assistant("Earlier answer"),user("Continue")}}
    local outbound,_,omitted,state=w.context(chat,3,compose)
    assert(#outbound==1 and omitted==2 and state=="existing")
    assert(outbound[1].content=="Continue")
end)
test("Retry uses original target and never future turns",function()
    local chat={Messages={user("First"),assistant("Answer"),user("Later"),assistant("Later answer")}}
    local _,_,_,first=w.context(chat,1,compose)
    local outbound,_,_,later=w.context(chat,3,compose)
    assert(first=="new" and later=="existing" and #outbound==3 and outbound[3].content=="Later")
end)
test("unanswered or malformed history is unknown, not falsely new",function()
    local chat={Messages={user("Failed previous request"),user("Retry")}}
    local _,_,_,state=w.context(chat,2,compose)
    assert(state=="unknown" and w.sessionContinuity(nil,1)=="unknown")
    assert(w.continuityHint(state):find("uncertain",1,true))
end)
test("independent chat records never share a continuity signal",function()
    local a={Messages={user("One"),assistant("Answer"),user("Two")}}
    local b={Messages={user("One")}}
    assert(w.sessionContinuity(a,3)=="existing")
    assert(w.sessionContinuity(b,1)=="new")
end)
test("bounded scan cannot imply remembered contents from older omitted turns",function()
    local chat={Messages={user("Old"),assistant("Old answer")}}
    for i=3,203 do chat.Messages[i]={role="system",text=""} end
    chat.Messages[204]=user("Now")
    assert(w.sessionContinuity(chat,204)=="unknown")
end)
