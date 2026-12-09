local function check(name,condition)
    assert(condition,name)
    print("PASS",name)
end

local stage=Instance.new("Frame")
local c_scr=Instance.new("ScrollingFrame")
c_scr.Parent=stage
local tick=signal()
s.RunService={Heartbeat=tick}
local now=10
local os=setmetatable({clock=function() return now end},{__index=os})
local visible=true
loc.IsArcsenChatOpen=function() return visible end
loc.API.ActiveChatID="fixture"
loc.API.ChatUILimit="Limit"
loc.API.Active={APIKey="private_test_key"}
loc.API.Workspace={}
local hostEncodeID=0
s.HttpService.JSONEncode=function(_,value)
    hostEncodeID+=1
    local key='{"hostMockID":'..tostring(hostEncodeID)..'}'
    payloads[key]=value
    return key
end
local function copy(value)
    if type(value)~="table" then return value end
    local result={}
    for key,child in pairs(value) do result[key]=copy(child) end
    return result
end
s.HttpService.JSONDecode=function(_,value)
    assert(payloads[value],"Unexpected JSON input in simulation")
    return copy(payloads[value])
end

-- PRODUCTION SECTION

local function advance(count)
    for _=1,count do now+=0.04; tick:Fire(0.04) end
end
for _,wire in ipairs(wires) do
    local raw,prose,markerError=loc.API.ExtractChatUIMarker("Before "..wire.." after")
    local spec,descriptorError=loc.API.ValidateChatUIComponent(raw,nil,true)
    check("prompt wire validates and keeps surrounding prose: "..tostring(spec and spec.title or descriptorError),
        spec and prose=="Before  after" and not markerError)
end
for _,case in ipairs(invalid) do
    local spec,reason=loc.API.ValidateChatUIComponent(case.raw,nil,true)
    check(case.name,not spec and reason:find(case.code,1,true)
        and (not case.node or reason:find(case.node,1,true))
        and (not case.property or reason:find(case.property,1,true))
        and not reason:find("secret-test-content",1,true) and not reason:find("private_test_key",1,true))
end
local motion=assert(loc.API.ValidateChatUIComponent(motionRaw,nil,true))
check("mount the prompt's motion descriptor",loc.API.CreateChatUIComponent(motion,"fixture"))
local motionContext=loc.API.ChatUIContextByChat.fixture
advance(4)
check("motion coordinates reach actual Position conversion",
    motionContext.instances.tile.Position.X.Scale>0 and motionContext.instances.tile.Position.X.Scale==motionContext.state.x)
motionContext.root:Destroy()
check("motion root destruction disconnects Heartbeat",motionContext.destroyed and tick:Count()==0)

local spec=assert(loc.API.ValidateChatUIComponent(gameRaw,nil,true))
check("mount original local obstacle game",loc.API.CreateChatUIComponent(spec,"fixture"))
local context=loc.API.ChatUIContextByChat.fixture
local nodes=context.instances
check("protected root and one handler",context.root.Parent==c_scr and context.root.ClipsDescendants and tick:Count()==1 and #context.propertyErrors==0 and nodes.touch:IsDescendantOf(context.root))
local touch=setmetatable({UserInputType={Name="Touch"},KeyCode={Name="Unknown"}},{__simType="InputObject"})
nodes.touch.Activated:Fire(touch)
check("touch starts the game",context.state.phase=="Flying" and context.event.inputType=="Touch" and nodes.status.Text=="Flying")
local first=nodes.gateUpper.Position
advance(4)
check("gravity and obstacles advance via Heartbeat",context.state.v>-.3 and context.state.y~=0.46 and nodes.gateUpper.Position.X.Scale<first.X.Scale and nodes.gateLower.Position.X.Scale==nodes.gateUpper.Position.X.Scale)
nodes.touch.Activated:Fire(touch)
check("touch sets jump velocity",context.state.v==-.49)
local before=context.state.x
visible=false
advance(8)
check("hidden chat does not advance",context.state.x==before)
visible=true
loc.API.ActiveChatID="other"
advance(8)
check("another active chat does not advance",context.state.x==before)
loc.API.ActiveChatID="fixture"
for _=1,80 do
    if context.state.y>0.54 then nodes.touch.Activated:Fire(touch) end
    advance(1)
end
check("score increments once while clearing an obstacle",context.state.phase=="Flying" and context.state.score==1 and nodes.score.Text=="Score: 1")
-- Place the same running game immediately before a collision for deterministic boundary coverage.
context.state.y=0.20
context.state.v=0
context.state.x=0.25
advance(1)
check("obstacle overlap triggers game over",context.state.phase=="Game Over" and nodes.status.Text=="Game Over")
local stopped=context.state.x
advance(4)
check("game-over freezes motion",context.state.x==stopped)
nodes.touch.Activated:Fire(touch)
check("restart resets score, phase and positions",context.state.score==0 and nodes.score.Text=="Score: 0"
    and context.state.phase=="Flying" and nodes.gateUpper.Position.X.Scale==1 and nodes.glider.Position.Y.Scale==.46)
loc.API.ChatUIStoreState(context,"caption","95%")
loc.API.ChatUIApplyBinding(context,{instance=nodes.status,property="Text",state="caption",template="Progress {value}"})
check("template safely inserts percent signs",nodes.status.Text=="Progress 95%")
advance(120)
check("falling past the bottom triggers game over",context.state.phase=="Game Over")
local touchSignal=nodes.touch.Activated
context.root:Destroy()
check("destroy disconnects touch and heartbeat",context.destroyed and tick:Count()==0 and touchSignal:Count()==0 and #context.connections==0)

local connect=loc.API.ConnectChatUIEvents
loc.API.ConnectChatUIEvents=function(buildContext)
    connect(buildContext)
    buildContext.staging:Destroy()
end
local interrupted=loc.API.CreateChatUIComponent(motion,"fixture")
loc.API.ConnectChatUIEvents=connect
check("failed mount after connecting events also cleans Heartbeat",not interrupted and tick:Count()==0)

local conditionOk,conditionWhy=loc.API.ValidateChatUICondition({state="score",op="gte",value=10})
check("synthetic model condition rejected with schema reason",not conditionOk and conditionWhy:find("unknown condition field",1,true))
check("nested compound If matches exact comparator wire",
    loc.API.ValidateChatUICondition({["and"]={{state="score",greaterThanOrEqual=1},{["not"]={state="phase",equals="Done"}}}}))
check("If cannot accept multiple selectors",
    not loc.API.ValidateChatUICondition({state="phase",event="text",truthy=true}))
check("If cannot accept an expression in place of a leaf",
    not loc.API.ValidateChatUICondition({["$expr"]={op="eq",args={1,1}}}))

local function actionFailure(action,code,path)
    local node={id="canvas",class="Frame",events={Heartbeat={{type="If",condition={state="play",equals=true},["then"]={action}}}}}
    local data={title="Action diagnostic",state={play=true},root={class="Frame",children={node}}}
    local raw=s.HttpService:JSONEncode(data)
    local result,message=loc.API.ValidateChatUIComponent(raw,nil,true)
    return not result and message:find(code,1,true) and message:find(path,1,true),message
end
local route="nodes[canvas].events.Heartbeat[1].then[1]"
check("missing action discriminator reports nested handler and index",
    actionFailure({key="score",value=0},"ACTION_TYPE_REQUIRED",route..".type"))
check("non-string action discriminator is invalid",
    actionFailure({type=4},"ACTION_TYPE_INVALID",route..".type"))
local unknown,detail=actionFailure({type="SetPhysics"},"ACTION_UNSUPPORTED",route..".type")
check("safe unsupported action name included",unknown and detail:find("SetPhysics",1,true))
local concealed,redacted=actionFailure({type="api-secret!never-display"},"ACTION_UNSUPPORTED",route)
check("unsafe action text redacted",concealed and not redacted:find("never-display",1,true))
local unsafe={type="If",condition={state="play",equals=true},["then"]={type="SetState",key="score",value=0}}
check("nested then rejects a keyed action object",
    actionFailure(unsafe,"ACTION_ARRAY",route..".then"))
