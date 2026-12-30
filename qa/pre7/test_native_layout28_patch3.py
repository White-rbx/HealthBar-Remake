"""Exercise production Native wire protection, ordered error slots and compact layout policy."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess

src=Path("Arcsen.lua").read_text()
def part(a,b):
    i=src.index(a)
    return src[i:src.index(b,i)]

suite=r'''
local api={}
local loc={API=api}
local ver={sion="-pre.QA"}
local s={HttpService={}}
local function warn(...) end
local n=0
local function check(x) n+=1; assert(x,"case "..n) end
api.ChatPreferences={NewAIResponse=true}
api.GenerationTrace={
    native=function(stage,issue)return {stage=stage,code=issue.code,path=issue.path}end,
    json=function()return {stage="JSON Syntax",code="JSON_SYNTAX",path="native.shapes[4]"}end,
    format=function(i)return i.code end,
    capture=function()end,
    issue=function(stage,code,path)return {stage=stage,code=code,path=path}end,
}
api.NativeComponentIssue=function(d)
    if d.type=="image" or d.type=="chart" then return nil end
    if d.type=="interactive-panel" then return nil,{geometry=10} end
    return {code="INVALID_TYPE",path="$",reason="Unsupported display schema"}
end
api.ValidateNativeRecoveryObject=function(d)return api.NativeComponentIssue(d)==nil end
api.ValidateRequestedUI=function()end
api.RequestStage=function()end
api.UnknownResponseProtocol=function(t,_,mode,start)
    if mode=="NATIVE" then return nil,t:find("[[ARCSEN_NATIVE]]",start,true) end
    if not mode and t:find("[[BAD_PROTOCOL]]",1,true) then return "Unknown",t:find("[[BAD_PROTOCOL]]",1,true) end
end
api.NativeSchema={walkLeaves=function(d,visit)
    local function walk(node)
        if node.children then for _,x in ipairs(node.children)do walk(x)end else visit(node)end
    end
    walk(d.layout)
end}
s.HttpService.JSONDecode=function(_,json)
    local typeName=assert(json:match('^{"type":"([%a%-]+)"'))
    if typeName=="native-error" then
        local d={type=typeName}
        for k,v in json:gmatch('"([%a]+)":"([^"]*)"') do d[k]=v end
        for k,v in json:gmatch('"([%a]+)":(%d+)') do d[k]=tonumber(v) end
        return d
    elseif typeName=="image" then
        local asset=assert(json:match('"assetId":"(%d+)"'))
        assert(not json:find("BAD",1,true))
        return {type="image",assetId=asset}
    elseif typeName=="chart" then return {type="chart"} end
    return {type=typeName}
end
'''+part('loc.API.ScanNativeObject = function','loc.API.NativeScalar = function')+part(
    'loc.API.NativeBatch={}','loc.API.RenderNativeResponse = function'
) +part('loc.API.LayoutUnits={}','loc.API.NativeResponseFullPrompt = [=[')+part('function loc.API.ResolveUIResponse(','-- Store only sampling options')+r'''
api.NativeWireIssue=function(code)return {code=code,path="$",reason="Invalid"}end
api.NativeDiagnosticText=function()return "Safe diagnostic"end
local open,close="[[ARCSEN_NATIVE]]","[[/ARCSEN_NATIVE]]"
local function image(id)return open..'{"type":"image","assetId":"'..id..'"}'..close end
local apple,cat=image("11"),image("33")
local broken=open..'{"type":"image","assetId":BAD}'..close
local raw="Before\n"..apple.."\n"..broken.."\n"..cat.."\nAfter"
local meta={NativeResponseEnabled=true,RecoveryLimit=5,RecoveryAttempt=2}
local protected,entries=api.ProtectNativeResponse(raw,{finishReason="STOP"})
check(#entries==5 and entries[2].issue.code=="JSON_SYNTAX")
local _,_,failure,issue,keep=api.ResolveUIResponse(protected,{},meta,entries)
check(failure and issue and keep)
local restored=api.RestoreNativeResponse(protected,entries,meta)
check(not restored:find("BAD",1,true) and not restored:find("PLACEHOLDER",1,true))
check(restored:find(apple,1,true)<restored:find('"type":"native-error"',1,true))
check(restored:find('"type":"native-error"',1,true)<restored:find(cat,1,true))
check(restored:sub(1,7)=="Before\n" and restored:sub(-5)=="After")
local parts,found,problem=api.ParseNativeResponse(restored)
check(found and problem and #parts==7)
check(parts[2].data.assetId=="11" and parts[4].kind=="native-error" and parts[6].data.assetId=="33")
check(parts[4].error.code=="JSON_SYNTAX" and parts[4].error.path=="native.shapes[4]")
check(parts[4].error.attempted==2 and parts[4].error.limit==5)
check(api.NativeFailure.details(parts[4].error):find("2/5",1,true))
local groups,skip=api.NativeBatch.groups(parts)
check(#groups[parts[2]]==3 and groups[parts[2]][2]==parts[4])
check(skip[parts[3]] and skip[parts[5]] and not skip[parts[1]] and not skip[parts[7]])
local reset=api.RestoreNativeResponse(protected,entries,{NativeResponseEnabled=true,RecoveryLimit=0})
local resetParts=api.ParseNativeResponse(reset)
check(resetParts[4].error.attempted==0 and resetParts[4].error.limit==0)
-- A validated replacement takes the old slot and does not leave the failure descriptor.
entries[2].text=image("22"); entries[2].issue=nil; entries[2].parseIssue=nil
local fixed=api.RestoreNativeResponse(protected,entries,meta)
check(fixed:find(image("22"),1,true) and not fixed:find('"native-error"',1,true))
check(fixed:find(apple,1,true)<fixed:find(image("22"),1,true) and fixed:find(image("22"),1,true)<fixed:find(cat,1,true))
-- Sole malformed component preserves a display slot, never a fake successful block.
local solo,se=api.ProtectNativeResponse(broken,{finishReason="STOP"})
_,_,failure,issue,keep=api.ResolveUIResponse(solo,{},meta,se)
check(failure and keep)
local only=api.ParseNativeResponse(api.RestoreNativeResponse(solo,se,meta))
check(#only==1 and only[1].kind=="native-error")
_,_,failure,issue,keep=api.ResolveUIResponse(solo,{}, {NativeResponseEnabled=false},se)
check(failure and not keep)
_,_,failure,issue,keep=api.ResolveUIResponse("[[BAD_PROTOCOL]]"..solo,{},meta,se)
check(failure and not keep)
-- Independent bad blocks stay independent. No titles, code or payload from damaged values.
local multi,me=api.ProtectNativeResponse(broken.."\n"..apple.."\n"..broken,{finishReason="STOP"})
local mp=api.ParseNativeResponse(api.RestoreNativeResponse(multi,me,meta))
check(mp[1].kind=="native-error" and mp[3].kind=="block" and mp[5].kind=="native-error")
local fake=api.NativeFailure.wire({stage='bad"stage',code='SECRET\n',path='private"field',attempted=5,limit=5},"unknown",{RecoveryLimit=2})
check(not fake:find("SECRET",1,true) and not fake:find("private",1,true))
local fp=api.ParseNativeResponse(fake)
check(fp[1].kind=="native-error" and fp[1].error.attempted==0 and fp[1].error.limit==2)
check(api.NativeFailure.info({attempted=0/0,limit=math.huge}).attempted==0)
check(api.NativeFailure.hasSlots(me) and not api.NativeFailure.hasSlots({{displayProse=true,issue={}}}))
-- Real layout policy: small pictures and swatches group, text and complex scenes split.
local function panel(leaf)
    return {kind="block",validated=true,data={type="interactive-panel",layout={type="group",children={leaf}}}}
end
local picture=panel({type="illustration",viewBox={300,300}})
local wide=panel({type="illustration",viewBox={600,200}})
local graph=panel({type="graph"})
local swatch=panel({type="color-swatch"})
check(api.NativeBatch.compact(picture) and api.NativeBatch.compact(swatch))
check(not api.NativeBatch.compact(wide) and not api.NativeBatch.compact(graph))
local words={kind="text",text="Other content"}
local g=api.NativeBatch.groups({picture,words,swatch})
check(not g[picture] and not g[swatch])
g=api.NativeBatch.groups({picture,swatch,graph,wide})
check(#g[picture]==2 and not g[graph] and not g[wide])
local c,w=api.NativeBatch.plan(155,3);check(c==1 and w==155)
c,w=api.NativeBatch.plan(327,3);check(c==1 and w==327)
c,w=api.NativeBatch.plan(328,3);check(c==2 and w==160)
c,w=api.NativeBatch.plan(496,3);check(c==3 and w==160)
c,w=api.NativeBatch.plan(1000,6);check(c==3 and 3*w+16<=1000)
check(api.NativeBatch.plan(0,3)==1)
-- Physical screen pixels are converted once; the same logical width gives the same layout.
for _,factor in ipairs({0.5,1,1.5,2}) do
    local parent={FindFirstChildOfClass=function()return {Scale=factor} end}
    local host={Parent=parent,AbsoluteSize={X=496*factor,Y=100*factor}}
    local width=api.LayoutUnits.width(host)
    local cols,cell=api.NativeBatch.plan(width,4)
    check(width==496 and api.LayoutUnits.height(host)==100 and cols==3 and cell==160)
end
local pos,height=api.NativeBatch.positions(2,160,{100,170,80,90})
check(pos[1].x==0 and pos[2].x==168 and pos[2].y==0 and pos[3].y==178 and height==268)
pos,height=api.NativeBatch.positions(1,155,{100,170,80})
check(pos[2].y==108 and pos[3].y==286 and height==366)
pos,height=api.NativeBatch.positions(3,160,{50,50,125,90})
check(pos[3].x==336 and pos[4].x==0 and pos[4].y==133 and height==223)
print(n,"Pre.7.28 patch 3 native failure and compact layout checks passed")
'''
with TemporaryDirectory() as tmp:
    f=Path(tmp)/"test31.luau";f.write_text(suite)
    subprocess.run(["luau",str(f)],check=True)
# Source wiring: stable slot allocation/cleanup, local-only details, no bypass of recovery validator.
for needle in (
    "errorSlot(slot(part),part.error)",
    "local d=part.data; local p=slot(part)",
    'loc.API.NativeFailure.hasSlots(nativeProtected)',
    'loc.API.RestoreNativeResponse(segment.text,nativeProtected,requestMeta)',
    'loc.API.LayoutUnits.width(host)',
    'loc.API.LayoutUnits.height(child)',
    'scale:GetPropertyChangedSignal("Scale"):Connect(schedule)',
    'for _,connection in ipairs(connections) do connection:Disconnect() end',
    'button.Activated:Connect(function() info.Visible=not info.Visible end)',
    'if not entry.displayProse and (entry.issue or entry.parseIssue)',
    'if not stillRecovering() then',
    'if not api.ValidateNativeRecoveryObject(doc) then return nil end',
):
    assert needle in src,needle
print("12 Pre.7.28 patch 3 source wiring checks passed")
