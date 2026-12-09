local UAT={
    "Create an interactive 3D cube geometry calculator. Include a Native UI slider to change the cube size from 1 to 10 studs, live surface area and volume calculations, a two-way camera FOV slider, color selection, and a Reset View button. Use shared state and native property bindings.",
    "Create an illustrative interactive 3D solar system with orbiting planets using declarative motion tracks. Include Native UI Play and Pause controls, camera rotation, zoom and Reset View. Do not use executable Lua scripts.",
    "Make a playable Flappy Bird-style game using Generative UI. Include touch controls, gravity, moving obstacles, collision detection, score, game over and restart. Use only supported property bindings, state, events and conditional logic."
}
local castle="นายลองสร้าง Castle ได้ไหม"
loc.API.ChatPreferences={NewAIResponse=true}
loc.API.GetTaskSummary=function(text) return text or "" end
loc.API.GetRuntimeIdentity=function() return "QA identity" end
loc.API.GetAllowAIPolicy=function() return {enabled=true} end
loc.API.ChatLuaAccessMode="Allow"
loc.API.NativeMath={enabled=function() return true end}
loc.API.Workspace.personalPrompt=function() return "" end
loc.API.NativeResponsePrompt="TEST_NATIVE_BASE"
loc.API.Workspace.stopWatchdog=function(meta) if meta then meta.watchdogStopped=true end end
loc.API.Workspace.restoreDraft=function(_,chat) chat.restored=true end
loc.API.CorePrompt=core443
loc.API.GenerativeUIPrompt=generative443
loc.API.HybridUIPrompt="TEST_HYBRID"

local function plan(id,text,index)
    local route,required,guide,intent=loc.API.GetResponseRoute(id,text,index)
    local prompt,sections=loc.API.BuildSystemPrompt(id,text,route,guide,intent)
    return {route=route,ExpectsChatUI=required,SceneIntent=intent,ChatUIMode=loc.API.ChatUIMode},prompt,sections
end
for _,context in ipairs({"fresh","existing"}) do
    loc.API.ChatData[context]={Messages=context=="fresh" and {} or {
        {role="user",text="Show me a table"},{role="assistant",text="table"}}}
    for index,text in ipairs(UAT) do
        local meta,prompt=plan(context,text)
        verify(context.." exact UAT "..index,meta.route=="Generative" and meta.ExpectsChatUI and
            ((index<3 and meta.SceneIntent and meta.SceneIntent.native and meta.SceneIntent.motion==(index==2)
             and prompt:find("SCENE OUTPUT REQUIRED",1,true) and prompt:find("scene3d.native",1,true)
             and not prompt:find("SINGLE WIRE CONTRACT",1,true) and not prompt:find("TEST_HYBRID",1,true)) or
             (index==3 and not meta.SceneIntent and prompt:find("SINGLE WIRE CONTRACT",1,true)))
            and not prompt:find("TEST_NATIVE_BASE",1,true))
    end
end

local function wireFor(title)
    for raw,item in pairs(promptExamples) do
        if item.title==title then return "[[ARCSEN_UI:"..raw.."]]" end
    end
    error("Missing prompt example")
end

local cubeSpec=select(1,loc.API.ResolveUIResponse(wireFor("Cube"),nil,(plan("fresh",castle))))
local histories={
    fresh={},
    discussion={{role="user",text="What is a 3D model?"},{role="assistant",text="An explanation of viewports."}},
    success={{role="user",text="Build a solar system"},{role="assistant",uiComponent=cubeSpec}},
    failed={{role="user",text=UAT[1],canRetry=true,uiSceneIntent={native=true,motion=false}}}
}
for name,messages in pairs(histories) do
    loc.API.ChatData[name]={Messages=messages}
    local meta,prompt=plan(name,castle)
    verify("exact Castle request · "..name,meta.SceneIntent and prompt:find("3D VIEWPORT CONTRACT",1,true))
end
for _,text in ipairs({"สร้างบ้านให้หน่อย","ทำเมืองเล็กๆ","สร้างโลกจำลอง","Create a castle","Make a little city","Build a solar system","Show me an interactive cube"}) do
    verify("natural creation: "..text,loc.API.GetSceneIntent(text,"fresh"))
end
for _,text in ipairs({"Explain how a 3D cube works","How do I build a solar system?","Compare 3D castle models",
    "Write a story about a castle","What is a ViewportFrame?","เขียนโค้ดสร้างบ้าน","Show a 2D floor plan for a house"}) do
    verify("no unsolicited scene: "..text,not loc.API.GetSceneIntent(text,"fresh"))
end
verify("follow-up sees successful and failed scene turns",
    loc.API.GetSceneIntent("Add controls to the previous model","success").native and
    loc.API.GetSceneIntent("Make it rotate faster","success") and loc.API.GetSceneIntent("Try again","failed").native)
verify("fresh unrelated adjustment does not infer scene",not loc.API.GetSceneIntent("Make it rotate faster","fresh"))
verify("mixed Thai/English bridge and animation",
    loc.API.GetSceneIntent("สร้าง 3D cube พร้อม Native UI และให้โคจร","fresh").motion
    and loc.API.GetSceneIntent("สร้าง 3D cube พร้อม Native UI และให้โคจร","fresh").native)

local model=plan("fresh",UAT[1])
local orbit=plan("fresh",UAT[2])
local specimen,_,issue=loc.API.ResolveUIResponse(wireFor("Solar system (illustrative)"),nil,orbit)
verify("integrated motion scene passes output gate",specimen and not issue)
local geometry=loc.API.ResolveUIResponse(wireFor("Cube geometry"),nil,model)
local defs,order=loc.API.ValidateNativeInteractivePanel(geometry.scene3d.native.panel)
local values=loc.API.NativeSchema.initial(defs,order)
verify("example measures six faces",values.area==24 and values.volume==8)
local function rejects(name,wire,meta,expected,info,protected)
    local _,_,reason=loc.API.ResolveUIResponse(wire,info,meta,protected)
    verify(name,reason and reason:find(expected,1,true))
end
rejects("plain response cannot satisfy scene", "Created a cube.",model,"SCENE_REQUIRED")
rejects("standalone Native response rejected","Protected block",model,"WRONG_ROUTE",nil,
    {{text='[[ARCSEN_NATIVE]]{"type":"heading","text":"Only Native"}[[/ARCSEN_NATIVE]]'}})
rejects("valid geometry without bridge is incomplete",wireFor("Cube"),model,"BRIDGE_REQUIRED")
rejects("valid bridge without motion is incomplete",wireFor("Model editor"),orbit,"MOTION_REQUIRED")
rejects("truncated scene cannot commit",wireFor("Cube"),model,"TRUNCATED",{truncated=true})
rejects("missing close is retryable",'[[ARCSEN_UI:{"scene3d":[',model,"Marker extraction")
rejects("invented castle marker and descriptor rejected",
    "[[ARCSEN_STATE:Good|#112233|#FFFFFF]]\n[[ARCSEN_3D_VIEWPORT:CastleScene|pos:0,5,-15|rot:0,45,0|zoom:1.5]]\n{\"mesh\":\"tower\"}",
    plan("fresh",castle),"UNKNOWN_PROTOCOL")
local bad='{"title":"bad","scene3d":{"nodes":[{"id":"cube","class":"Part","properties":{"mesh":"tower","pos":[0,0,0],"Color":"#000000"}}]}}'
promptExamples[bad]={title="bad",scene3d={nodes={{id="cube",class="Part",properties={mesh="tower",pos={0,0,0},Color="#000000"}}}}}
rejects("fabricated scene fields rejected","[[ARCSEN_UI:"..bad.."]]",model,"SCENE_NODE_1")
for _,literal in ipairs({'Use `[[ARCSEN_3D_VIEWPORT:example]]` as quoted text.',
    'Example "[[ARCSEN_3D_VIEWPORT:demo]]" is unsupported.',
    '> [[ARCSEN_3D_VIEWPORT:quoted]]','```text\n[[ARCSEN_3D_VIEWPORT:example]]\n```'}) do
    verify("literal marker preserved",not loc.API.UnknownResponseProtocol(literal,true))
end

local savedUser={role="user",text=castle,uiResponseRoute="Generative",uiSceneIntent={native=true,motion=false}}
local messageList={{role="assistant",text="Previous success"},savedUser}
local retryChat={Messages=messageList,Busy=true,RequestGenerationId=7,RequestMeta={Committing=true}}
loc.API.ChatData.fail=retryChat
loc.API.FailGeneration("fail",7,2,"Output contract · SCENE_REQUIRED")
verify("established chat can retry a rejected output after commit phase began",
    savedUser.canRetry and not retryChat.Busy and retryChat.RequestGenerationId==8
    and retryChat.RequestMeta.Cancelled and retryChat.RequestMeta.watchdogStopped and #messageList==2)
loc.API.FailGeneration("fail",7,2,"stale request")
verify("stale failure cannot overwrite current diagnostic",savedUser.requestError:find("SCENE_REQUIRED",1,true))
local sends=0
loc.API.GenerateResponseCore=function(id,index,variant,manual)
    sends+=1
    assert(id=="fail" and index==2 and not variant and manual and savedUser.uiSceneIntent.native)
    retryChat.Busy=true
    return true
end
verify("no automatic Retry sent",sends==0)
verify("manual Retry sends once and preserves the user turn",loc.API.RetryUserMessage("fail",2) and sends==1
    and #messageList==2 and not loc.API.RetryUserMessage("fail",2))
local previous={role="assistant",text="Successful variant"}
retryChat.Messages[3]=previous
retryChat.Busy=true
retryChat.RequestGenerationId=12
retryChat.RequestMeta={Committing=true,WorkspaceRetry=true}
loc.API.FailGeneration("fail",12,2,"Rejected candidate variant")
verify("failure leaves successful variant untouched",retryChat.Messages[3]==previous and not retryChat.Busy)
print("CORE_AND_GUIDE_BYTES",#core443,#generative443)
rejects("unrelated Native bindings do not satisfy requested two-way FOV",
    wireFor("Model editor"),model,"CAMERA_BINDING_REQUIRED")
local limited=plan("fresh","Create a 3D model and import an asset")
rejects("unsupported explicit asset import diagnosed",wireFor("Cube"),limited,"UNSUPPORTED_SCENE_CAPABILITY")
loc.API.ChatUIMode="Don't"
rejects("disabled Chat UI Generator prevents scene creation",wireFor("Cube"),model,"permission")
loc.API.ChatUIMode="Allow"
loc.API.ChatPreferences.NewAIResponse=false
rejects("disabled Native controls fail visibly instead of dropping the bridge",wireFor("Cube geometry"),model,"New AI Response")

loc.API.ProviderByModel={original="Provider A",alternate="Provider A",unrelated="Provider B"}
loc.API.GetModelMaxTokens=function() return 16000 end
loc.API.GetTemperatureMax=function() return 2 end
local options=loc.API.SafeRetryOptions({Model="original",Temperature=.5,Token=8000,APIKey="secret"})
local live={Model="alternate",APIKey="runtime-key"}
verify("retry options persist no credential and reapply original sampling config",
    options.APIKey==nil and loc.API.ApplyRetryOptions(live,options) and live.Model=="original" and live.Token==8000 and live.APIKey=="runtime-key")
local changed={Model="unrelated",APIKey="provider-b-key"}
verify("retry never crosses providers with current credentials",
    not loc.API.ApplyRetryOptions(changed,options) and changed.Model=="unrelated")

local discussion='Use `[[ARCSEN_UI:{"title":"Example"}]]` as a quoted marker.'
local literalSpec,literalProse,literalError=loc.API.ResolveUIResponse(discussion,nil,{ChatUIMode="Allow"})
verify("quoted supported marker stays ordinary prose",not literalSpec and not literalError and literalProse==discussion)
