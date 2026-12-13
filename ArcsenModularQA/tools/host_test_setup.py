from pathlib import Path
w=Path(__file__).resolve().parent.parent
t=w/'bundle-tests'
p=w/'dist'/'Arcsen_Private_QA.lua'
body=p.read_bytes().removesuffix(b'\nreturn Bundle\n')
names='game, typeof, Instance, Enum, UDim, UDim2, Vector2, Vector3, CFrame, Color3, ColorSequence, task, TweenInfo'
# Test-only lexical API binding, no changes to any module body or wrapper.
(t/'BundleHostTest.lua').write_bytes(('local '+names+'\n').encode()+body+('''\nreturn {Bundle=Bundle, resolve=resolve, launch=launchOwnedLocalScript, bind=function(api)
    '''+names+''' = api.game, api.typeof, api.Instance, api.Enum, api.UDim, api.UDim2, api.Vector2, api.Vector3, api.CFrame, api.Color3, api.ColorSequence, api.task, api.TweenInfo
end}
''').encode())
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
(t/'BundleAutoHostTest.lua').write_bytes(b'return function(api, script)\nlocal warn = api.warn or function() end\n'+('local '+names+' = api.game, api.typeof, api.Instance, api.Enum, api.UDim, api.UDim2, api.Vector2, api.Vector3, api.CFrame, api.Color3, api.ColorSequence, api.task, api.TweenInfo\n').encode()+p.read_bytes()+b'\nend\n')
