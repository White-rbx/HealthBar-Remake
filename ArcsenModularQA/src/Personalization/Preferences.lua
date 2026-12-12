-- Canonical validated settings. Display/retention choices do not weaken hard budgets.
local Pack=if script then require(script.Parent.Parent.Animation.AnimationPack) else require("../Animation/AnimationPack")
local Instructor=if script then require(script.Parent.Parent.IntelligentUI.Instructor) else require("../IntelligentUI/Instructor")
local P={}
P.defaults={GlobalMemory=false,ReferenceChatHistory="On Request",MaximumReferencedChats=3,AINickname="Arcsen",UserNickname="User",WelcomePrompt="What's on your list?",
    UserAlignment="Right",AutoResizeInput=true,Theme="Host",NoLazyRender=false,
    AssistantColor="Auto",UserColor="Auto",CustomBackground="#111827",CustomPanel="#263446",CustomText="#F4F7FC",
    MessageTextSize=16,MessageFont="SourceSans",ChatBackgroundTransparency=0,
    ChatTextLimit="No Limit",ChatHeightLimit="None",RetentionMessages=10000,SettingsUsageSort=true,
    MascotEnabled=false,PetEnabled=false,MascotSoundEnabled=false,MascotAnimation=true,PetAnimation=true,
    MascotVariant="Arcsen (Fursuit)",PetVariant="Arcsen (Fursuit)",CustomAnimationPack=Pack.DEFAULT,Personality="Default",LearningLevel="Automatic",TeachingMode="Direct Explanation",
    MedicalWaveformWindow=4,PhysicsSimulationSpeed=1,AllowAI=true,URLConnection=false,OpenExplorer=false,AllowCam=false,AllowDownloadFile=false,AllowMedia=false,AllowAssetSearch=false,AllowDrawing=false,InspectionRows=10}
local function integer(v,a,b) return type(v)=="number" and v%1==0 and v>=a and v<=b end
local function text(v,n) return type(v)=="string" and #v<=n and utf8.len(v)~=nil and not v:find("[%z\1-\8\11\12\14-\31\127]") end
function P.color(v,allowAuto)
    if type(v)~="string" or #v>48 then return nil end
    v=v:match("^%s*(.-)%s*$")
    if allowAuto and v:lower()=="auto" then return "Auto" end
    local h=v:match("^#?(%x%x%x%x%x%x)$")
    if h then return "#"..h:upper() end
    local rgb=v:lower():match("^rgb%((.*)%)$") or v
    local r,g,b=rgb:match("^%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*,%s*(%d%d?%d?)%s*$")
    if r then
        r,g,b=tonumber(r),tonumber(g),tonumber(b)
        if integer(r,0,255) and integer(g,0,255) and integer(b,0,255) then return string.format("#%02X%02X%02X",r,g,b) end
    end
    return nil
end
function P.normalize(key,value)
    if key=="GlobalMemory" then
        if type(value)=="boolean" then return value,true end
    elseif key=="ReferenceChatHistory" then
        if table.find({"Off","On Request","Auto"},value) then return value,true end
    elseif key=="MaximumReferencedChats" then
        if type(value)=="string" and #value<=2 then value=tonumber(value) end
        if integer(value,1,10) then return value,true end
    elseif key=="AINickname" or key=="UserNickname" or key=="WelcomePrompt" then
        if text(value,480) and value:match("%S") then return value,true end
    elseif key=="Personality" or key=="LearningLevel" or key=="TeachingMode" then
        local list=key=="Personality" and Instructor.PERSONALITIES or key=="LearningLevel" and Instructor.LEVELS or Instructor.MODES
        if table.find(list,value) then return value,true end
    elseif key=="MedicalWaveformWindow" or key=="PhysicsSimulationSpeed" then
        if table.find(key=="MedicalWaveformWindow" and {2,4,6} or {.5,1,2},value) then return value,true end
    elseif table.find({"AllowAI","URLConnection","OpenExplorer","AllowCam","AllowDownloadFile","AllowMedia","AllowAssetSearch","AllowDrawing"},key) then
        if type(value)=="boolean" then return value,true end
    elseif key=="InspectionRows" then
        if value==10 or value==20 then return value,true end
    elseif key=="CustomAnimationPack" then
        local pack=Pack.decode(value); if pack then return Pack.encode(pack),true end
    elseif key=="MascotVariant" or key=="PetVariant" then
        if table.find({"Arcsen (Fursuit)","Arcsen (Lucide icon + Rotation)","Custom"},value) then return value,true end
    elseif key=="MascotEnabled" or key=="PetEnabled" or key=="MascotAnimation" or key=="PetAnimation" or key=="MascotSoundEnabled" then
        if type(value)=="boolean" then return value,true end
    elseif key=="Theme" then
        if table.find({"Host","Dark","Light","Custom"},value) then return value,true end
    elseif key=="UserAlignment" then if value=="Left" or value=="Right" then return value,true end
    elseif key=="AutoResizeInput" or key=="NoLazyRender" or key=="SettingsUsageSort" then
        if type(value)=="boolean" then return value,true end
    elseif key=="AssistantColor" or key=="UserColor" or key=="CustomBackground" or key=="CustomPanel" or key=="CustomText" then
        local c=P.color(value,key=="AssistantColor" or key=="UserColor"); if c then return c,true end
    elseif key=="MessageFont" then if table.find({"SourceSans","Gotham","Code"},value) then return value,true end
    elseif key=="MessageTextSize" or key=="RetentionMessages" or key=="ChatBackgroundTransparency" or key=="ChatTextLimit" or key=="ChatHeightLimit" then
        if key=="ChatTextLimit" and value=="No Limit" or key=="ChatHeightLimit" and value=="None" then return value,true end
        if type(value)=="string" and #value<=20 and value:match("^%s*%d+%.?%d*%s*$") then value=tonumber(value) end
        if key=="ChatBackgroundTransparency" then
            if type(value)=="number" and value>=0 and value<=1 and value==value then return math.floor(value*100+.5)/100,true end
        elseif key=="MessageTextSize" and integer(value,12,24) then return value,true
        elseif key=="RetentionMessages" and integer(value,150,10000) then return value,true
        elseif key=="ChatTextLimit" and integer(value,50,32768) then return value,true
        elseif key=="ChatHeightLimit" and integer(value,100,1000) then return value,true end
    end
    return nil,false
end
function P.sanitize(raw,strict)
    local out=table.clone(P.defaults)
    if type(raw)~="table" then if strict then return nil,"INVALID_SETTINGS" end; return out end
    for k,v in pairs(raw) do
        local normalized,ok=P.normalize(k,v)
        if ok then out[k]=normalized elseif strict then return nil,"INVALID_SETTING" end
    end
    return out
end
function P.rgb(hex)
    return tonumber(hex:sub(2,3),16),tonumber(hex:sub(4,5),16),tonumber(hex:sub(6,7),16)
end
return P
