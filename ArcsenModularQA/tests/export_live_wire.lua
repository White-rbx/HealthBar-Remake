-- Synthetic fixtures emitted by the actual client pipeline for backend cross-language validation.
local Adapter=require("../src/Providers/ProviderAdapters")
local A=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Seed=require("./MemoryFixtures")
local Json=require("../src/Core/Json")
local function run(prompt,recall,model)
    local m=Mock.new()
    local cfg=assert(Adapter.createLive({ok=true,ttlSeconds=300,maxConcurrent=1,models={
      {id="openai:"..model,model=model,format="openai-chat",reasoning={"Medium","High"},off="none",maxTokens=2048,structuredOutput="arcsen-v1"}}},
      {authorize=function()return true end,send=function(envelope,cb)print(assert(Json.encode(envelope)));return function()end end}))
    local a=assert(A._new(m.env,m.parent,{provider=cfg,memoryAccount=function()return "synthetic-owner" end,memoryAuthorize=function()return true end}))
    assert(a:open())
    if recall then local _,_,_,_,id=Seed.seed(a.state);assert(a:selectChat(id)) end
    assert(a:updateDraft(prompt))
    if recall then
        assert(not a:submit());for _=1,150 do m:advance(.02)end
        local id=a.state.activeId;local r=assert(a.engine.memory:review(id));assert(a.engine.memory:decide(id,r.id,true))
    end
    assert(a:submit());a:destroy();m:drain();assert(m:count()==0 and m:timerCount()==0)
end
run("สวัสดี",false,"gpt-5.4-mini")
run("Make a chart",false,"gpt-5.4-nano")
run("Recall our solar garden",true,"gpt-5.4-mini")
