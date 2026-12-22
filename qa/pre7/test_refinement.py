"""Pre.7.15. Run from repository root with luau on PATH. No requests or Roblox writes."""
from pathlib import Path
import subprocess
import tempfile

source = Path('Arcsen.lua').read_text(encoding='utf-8')


def part(start, stop):
    i = source.index(start)
    return source[i:source.index(stop, i)]


suite = r'''
local n=0
local function check(ok)
    n+=1
    assert(ok,"check "..n)
end
local api={Models={},ProviderByModel={},Workspace={clean=function(x)return x end,redact=function(x)return x end}}
local loc={API=api}
local s={HttpService={JSONEncode=function(_,x)return type(x)=="table" and x.PreferredName or tostring(x)end}}
local w=api.Workspace
local limits={
''' + part('    MaxTokensByModel = {','    ChatData = {},') + '''
}
''' + part('loc.API.ProviderModels = {','loc.API.Active = table.clone') + part(
    '    local models={\n        ["gpt-6-luna"]','    local uses={}'
) + r'''
for _,model in ipairs(api.Models) do
    check(models[model]==api.ProviderByModel[model] and limits.MaxTokensByModel[model]>0)
end
for old,new in pairs(api.LegacyModelMigration) do
    check(api.ProviderByModel[new] and not api.ProviderByModel[old])
end
check(api.LegacyModelMigration["gemini-4-argon"]=="gemini-4-carbon")
check(api.ProviderByModel["gpt-6.3-astra"]=="OpenAI")
check(api.ProviderByModel["claude-sonnet-5-6"]=="Claude")
''' + part('loc.API.GetRuntimeIdentity = function()', 'loc.API.UpdateMegText =') + part(
    '    w.reactions={','    w.personalPrompt=function()'
) + r'''
w.personal={Personality="Default"}
local identity=api.GetRuntimeIdentity()
w.personal.Personality="Literally Friend"
check(not api.GetRuntimeIdentity():find("general%-purpose"))
w.personal.Personality="Friendly"
check(api.GetRuntimeIdentity()==identity)
local line,r,k=w.parseExtras("[react:WOW] [sticker:Night] hey",true,true)
check(line=="hey" and r=="wow" and k=="night")
check(#w.landscape(k).shapes==8 and not w.landscape("url"))
local _,react,sticker=w.parseExtras("[react:nice] [sticker:pet] ARCSEN_OPEN_MUSIC",true,true)
check(not react and not sticker)
local allow=true
local tools={allowed=function()return allow end}
local game={}
local service={ClassName="Workspace",Parent=game,Name="Workspace"}
local obj={ClassName="Part",Parent=service,Name="Block",Transparency=0}
function obj:HasTag(tag)return tag=="ArcsenInspectable" or self.edit end
function obj:IsA(class)return class=="BasePart" end
function obj:GetFullName()return self.Parent.Name.."."..self.Name end
local now=1
local os={clock=function()return now end}
''' + part('    local explorer={requests=', '    loc.API.OwnedInspector=addset(') + r'''
local chat={}
check(not explorer.permitted(obj))
explorer.world=true
check(explorer.permitted(obj) and not explorer.editable(obj))
obj.edit=true
check(not explorer.proposal(obj,1.01,chat) and not explorer.proposal(obj,0/0,chat))
local function propose()return explorer.proposal(obj,0.5,chat)end
local p=propose()
check(p and obj.Transparency==0)
check(not explorer.approve(p,{}) and not explorer.approve(p,chat))
p=propose();allow=false
check(not explorer.approve(p,chat))
allow=true;p=propose();now+=61
check(not explorer.approve(p,chat))
p=propose();obj.Name="Other"
check(not explorer.approve(p,chat))
p=propose();obj.Transparency=0.1
check(not explorer.approve(p,chat))
p=propose();obj.Parent=nil
check(not explorer.approve(p,chat))
obj.Parent=service
shared={chat=chat,ref=obj,path=obj:GetFullName(),prefix="selection",old=obj.Transparency,expires=now+30}
check(not explorer.context(chat,"wrong") and not explorer.context({},"selection"))
local ctx=explorer.context(chat,"selection edit")
check(not explorer.offer(ctx,chat,"ARCSEN_OPEN_EXPLORER Parent foo"))
p=explorer.offer(ctx,chat,"ARCSEN_OPEN_EXPLORER Transparency 0.5")
check(p and obj.Transparency==0.1 and not explorer.offer(ctx,chat,"ARCSEN_OPEN_EXPLORER Transparency 0.5"))
check(explorer.approve(p,chat) and obj.Transparency==0.5 and not explorer.approve(p,chat))
shared={chat=chat,ref=service,path="Workspace",prefix="page",expires=now+30,stack={{ref=service}},children={{ref=obj}}}
function service:GetFullName()return self.Name end
check(not explorer.offer(shared,chat,"ARCSEN_OPEN_EXPLORER In 2"))
local page=shared
local nav=explorer.offer(shared,chat,"ARCSEN_OPEN_EXPLORER In 1")
check(nav and nav.navigate[2].ref==obj and #page.stack==1)
shared=page
check(#explorer.offer(shared,chat,"ARCSEN_OPEN_EXPLORER Out").navigate==0)
service.ClassName="CoreGui"
check(not explorer.permitted(obj))
api.WebTurn={snippet=function(text)return text end}
api.WebSearchMode="Allow"
explorer.cache(chat,"https://example.com/classes/Part","bad")
check(not docs[chat])
explorer.cache(chat,explorer.url("Part"),"summary")
check(docs[chat].text=="summary" and docs[chat].expires==now+600)
local function signal()
    local sig={}
    function sig:Connect(cb)
        self.cb=cb
        return {Disconnect=function()self.cb=nil end}
    end
    return sig
end
local Color3={fromRGB=function(r,g,b)return r..","..g..","..b end,new=function()return "white" end}
local ColorSequence={new=function(a,b)return a.."->"..b end}
local function node(kind,parent)
    local t={Name=kind,Parent=parent,BackgroundColor3="base",BorderColor3="border",Color="gradient",events={}}
    function t:IsA(k)return k==kind or (kind=="Frame" and k=="GuiObject")end
    function t:FindFirstChildOfClass()return true end
    function t:GetPropertyChangedSignal(key)self.events[key]=signal();return self.events[key]end
    return t
end
local root=node("Frame")
root.DescendantAdded=signal();root.DescendantRemoving=signal()
local panel=node("Frame",root)
local art=node("Frame",root);art.Name="NativeIllustration"
local gradient=node("UIGradient",panel)
function root:GetDescendants()return {panel,gradient,art}end
''' + part('    function tools.reviewTheme(', '    loc.API.PermissionReview=addset(') + r'''
tools.reviewTheme(root,true)
check(root.BorderColor3=="255,0,0" and gradient.Color=="255,0,0->255,170,0")
check(panel.BackgroundColor3~="base" and art.BackgroundColor3=="base")
local later=node("Frame",root)
root.DescendantAdded.cb(later)
check(later.BackgroundColor3==panel.BackgroundColor3)
root.DescendantRemoving.cb(later)
check(later.BackgroundColor3=="base")
panel.BackgroundColor3="custom"
panel.events.BackgroundColor3.cb()
check(panel.BackgroundColor3~="custom")
tools.reviewTheme(root,false)
check(panel.BackgroundColor3=="custom" and gradient.Color=="gradient" and root.BorderColor3=="border")
check(not root.DescendantAdded.cb and not panel.events.BackgroundColor3.cb)
print(n,"refinement checks passed")
'''
with tempfile.TemporaryDirectory() as temp:
    test = Path(temp) / 'refinement.luau'
    test.write_text(suite, encoding='utf-8')
    subprocess.run(['luau', str(test)], check=True)
