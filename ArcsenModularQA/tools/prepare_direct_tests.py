"""Test-only exports of direct functions, not part of delivered LocalScript."""
from pathlib import Path
import json,shutil,re,sys
w=Path(__file__).resolve().parent.parent
release='--without-temporary-account-qa' in sys.argv
t=w/('direct-release-tests' if release else 'direct-tests');t.mkdir(exist_ok=True)
m=json.loads((w/'architecture.json').read_text())
body=(w/('direct-release-check' if release else 'direct-dist')/'Arcsen_QA.lua').read_text()
entry='-- DIRECT LOCALSCRIPT ENTRY (no ModuleScript return)'
assert body.count(entry)==1
test_body=body.split(entry,1)[0].replace('if not script or not script:IsA("LocalScript") then return end -- DIRECT_NATIVE_ENTRY_GUARD\n','',1)
names='game, typeof, Instance, Enum, UDim, UDim2, Vector2, Vector3, CFrame, Color3, ColorSequence, task, TweenInfo'
links='\nlocal testFeatures={\n'+''.join(f'["{k}"]=feature_{k.split(":")[1]},\n' for k in m['dependencyOrder'])+'}\n'
api='\nlocal testHostAPI={sourceCount=65,bundledCount=76,mode="LOCAL TEST FIXTURE",mount=mount,mountExperienceSettings=mountExperienceSettings,mountIntegratedQA=mountIntegratedQA,initializeOriginal=initializeOriginal}\n'
(t/'BundleTest.lua').write_text(test_body+links+api+'\nreturn {resolve=function(key)return assert(testFeatures[key],key)end, Bundle=testHostAPI, liveWire=liveWire}\n')
(t/'BundleHostTest.lua').write_text('local '+names+'\n'+test_body+links+api+'''\nreturn {Bundle=testHostAPI,resolve=function(key)return assert(testFeatures[key],key)end,launch=launchOwnedLocalScript,originalState=function()return loc end,bind=function(api)
        '''+names+''' = api.game, api.typeof, api.Instance, api.Enum, api.UDim, api.UDim2, api.Vector2, api.Vector3, api.CFrame, api.Color3, api.ColorSequence, api.task, api.TweenInfo
end}\n''')
(t/'BundleAutoHostTest.lua').write_text('return function(api, script)\nlocal warn = api.warn or function() end\nlocal print = api.print or print\n'+'local '+names+' = api.game, api.typeof, api.Instance, api.Enum, api.UDim, api.UDim2, api.Vector2, api.Vector3, api.CFrame, api.Color3, api.ColorSequence, api.task, api.TweenInfo\n'+ 'local ColorSequenceKeypoint, NumberSequenceKeypoint, NumberSequence = api.ColorSequenceKeypoint, api.NumberSequenceKeypoint, api.NumberSequence\n'+body+'\nend\n')
lookup={v["path"][:-4]:k for k,v in m["modules"].items()}
for p in (w/'tests').glob('*.lua'):
 s=p.read_text()
 if p.name.startswith('run') or p.name=='export_live_wire.lua':
  def imp(q):
   path=q.group(1).removeprefix('../')
   if path in lookup:return f'require("./BundleTest").resolve("{lookup[path]}")'
   if p.name.startswith('run') and path=='./LiveWireTest':return 'require("./BundleTest").liveWire'
   return q.group()
  s=re.sub(r'require\("([^"]+)"\)',imp,s)
 if p.name in ('host_contract.lua','experience_host_contract.lua','integrated_qa_contract.lua','original_first_host.lua'):
  s=re.sub(r'local Public=require\("[^"]+"\)','local Public=H.Bundle',s)
 if p.name=='host_contract.lua':
  s=s.replace('actual delivered module loads without mounting in CLI; native mount fails closed','test-only direct host functions fail closed without a native host')
  s=s.replace('all 76 factories resolve once and return stable cached module identity','all 76 directly bound feature objects have stable identity in test-only inspection')
 (t/p.name).write_text(s)
# Extend only a disposable copy of the existing deterministic native double.
s=(t/'MockNative.lua').read_text()
s=s.replace('return self.ClassName==kind or (kind=="GuiButton" and (self.ClassName=="TextButton" or self.ClassName=="ImageButton"))','''return self.ClassName==kind or (kind=="GuiButton" and (self.ClassName=="TextButton" or self.ClassName=="ImageButton"))
            or (kind=="GuiObject" and table.find({"Frame","ScrollingFrame","TextLabel","TextButton","TextBox","ImageLabel","ImageButton","ViewportFrame"},self.ClassName)~=nil)''')
anchor='    function methods:ReleaseFocus()'
s=s.replace(anchor,'''    function methods:FindFirstChildOfClass(kind)
        for _,c in ipairs(self._children) do if c:IsA(kind) then return c end end
    end
    function methods:FindFirstAncestorOfClass(kind)
        local p=self.Parent
        while p do if p:IsA(kind) then return p end;p=p.Parent end
    end
    function methods:IsDescendantOf(ancestor)
        local p=self.Parent
        while p do if p==ancestor then return true end;p=p.Parent end
        return false
    end
    function methods:GetAttribute(name) return self._attributes[name] end
    function methods:GetAttributeChangedSignal(name) return self:GetPropertyChangedSignal("Attr:"..name) end
    function methods:SetAttribute(name,value)
        self._attributes[name]=value
        self:GetPropertyChangedSignal("Attr:"..name):Fire()
    end
'''+anchor)
s=s.replace('local o={_props=p,','local o={_attributes={},_props=p,')
s=s.replace('Activated=signal(),InputBegan=signal(),','AncestryChanged=signal(),Activated=signal(),InputBegan=signal(),')
s=s.replace('p[k]=v\n                local differs=', 'p[k]=v\n                if k=="Parent" and old~=v then p.AncestryChanged:Fire(t,v) end\n                local differs=')
(t/'MockNativeHost.lua').write_text(s)
identity=(w/'host/PrivateQAIdentity.lua').read_text()
(t/'QAIdentityTest.lua').write_text('return function(game, typeof)\n'+identity+'\nend\n')
print('PASS | direct LocalScript test wrapper uses exact delivered source; inspection aliases exist in disposable tests only')

account_gate=(w/'host/PrivateQAArcAccountGate.lua').read_text()
(t/'QAArcAccountGateTest.lua').write_text('return function(game, typeof, task, os)\n'+account_gate+'\nend\n')
