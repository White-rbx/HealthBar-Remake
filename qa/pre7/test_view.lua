local V=dofile((arg and arg[1]) or "pre7-2-test/NativeWebEvidenceView.lua")
local E=dofile((arg and arg[2]) or "pre7-1-test/NativeWebEvidence.lua")
local n=0
local function eq(a,b,msg) n=n+1;assert(a==b,(msg or tostring(n))..": "..tostring(a).." != "..tostring(b)) end
local function joined(t) return table.concat(t,"\n") end
local function has(s,v) return s:find(v,1,true)~=nil end
local function model(e) return V.buildModel({evidence=e}) end
local sample=E.inspect("gemini",{candidates={{groundingMetadata={
  groundingChunks={{web={uri="https://example.test/private?secret=123"}},{web={uri="https://example.test/other"}}},
  webSearchQueries={"SECRET_QUERY"},
  searchEntryPoint={renderedContent="<b>RAW_HTML</b>"}
},urlContextMetadata={urlMetadata={{urlRetrievalStatus="URL_RETRIEVAL_STATUS_SUCCESS"},{urlRetrievalStatus="URL_RETRIEVAL_STATUS_ERROR"}}}}}})
local m=model(sample)
eq(m.state,"sources_present")
eq(m.mode,"Off")
eq(m.fixture,true)
eq(m.detailAvailable,true)
eq(m.title,"Source metadata received")
eq(has(m.description,"not independently verified"),true)
local d=joined(m.details)
eq(has(d,"Provider: Gemini"),true)
eq(has(d,"Source metadata: 2 (unique entries: 2)"),true)
eq(has(d,"URL Context: 1 retrieved / 1 failed / 0 unknown"),true)
eq(has(d,"Search queries reported: 1"),true)
eq(has(d,"not rendered"),true)
eq(has(d,"example.test"),true)
for _,secret in ipairs({"SECRET_QUERY","RAW_HTML","secret=123","https://","/private"}) do eq(has(d,secret),false) end
eq(model(E.inspect("gemini",{})).state,"no_evidence")
eq(model(E.inspect("nothing",{})).state,"unsupported_provider")
eq(model(E.inspect("gemini",{candidates={{groundingMetadata={webSearchQueries={"q"}}}}})).state,"search_metadata_without_sources")
eq(model(E.inspect("gemini",{candidates={{urlContextMetadata={urlMetadata={{urlRetrievalStatus="URL_RETRIEVAL_STATUS_SUCCESS"}}}}}})).state,"url_context_only")
eq(model(E.inspect("gemini",{candidates={{groundingMetadata={groundingChunks={{web={uri="javascript:bad"}}}}}}})).state,"invalid_sources")
eq(model(E.inspect("openai",{output={{type="web_search_call",status="completed"}}})).state,"search_metadata_without_sources")
eq(V.buildModel(nil).state,"idle")
eq(V.buildModel({evidence={state="sources_present"}}).state,"idle")
eq(V.buildModel({evidence={diagnosticOnly=true,state="bad"}}).state,"idle")
for _,code in ipairs({"timeout","rate_limit","authentication","incompatible","transport","malformed","<b>SECRET_ERROR</b>"}) do
    local err=V.buildModel({error=code,evidence=sample})
    eq(err.state,"error")
    eq(err.detailAvailable,false)
    eq(#err.details,0)
    eq(has(err.description,"SECRET_ERROR"),false)
end
local spoof=model({diagnosticOnly=true,state="sources_present",provider="<b>SECRET_PROVIDER",hosts={"example.test","EXAMPLE.test","evil.test/<b>","https://a.test","a..test"},citationCount=0/0,uniqueSourceCount=-10,queryCount=math.huge})
d=joined(spoof.details)
eq(has(d,"Unknown"),true)
eq(has(d,"Source metadata: 0"),true)
eq(has(d,"queries reported: 0"),true)
eq(has(d,"SECRET_PROVIDER"),false)
eq(has(d,"evil.test"),false)
eq(has(d,"https://"),false)
eq(has(d,"a..test"),false)
local many={}
for i=1,64 do many[i]="host"..i..".test" end
local bounded=model({diagnosticOnly=true,state="sources_present",hosts=many,truncated=true})
d=joined(bounded.details)
eq(has(d,"host8.test"),true)
eq(has(d,"host9.test"),false)
eq(has(d,"56 additional hosts"),true)
eq(has(d,"scan limit reached"),true)

-- Lightweight mock of the Roblox Instance and signal contracts used by View.
-- This verifies the tree and transitions, not actual engine rendering.
local function signal()
    local cb,connection
    return {
        Connect=function(self,f) cb=f;connection={Connected=true,Disconnect=function(c)c.Connected=false end};return connection end,
        Fire=function(self) if connection and connection.Connected then cb() end end,
        connected=function()return connection and connection.Connected end
    }
end
local function new(class)
    local o={ClassName=class,children={},Name=class,Destroyed=false,Activated=signal()}
    function o:IsA(k) return k=="GuiObject" and (self.ClassName=="Frame" or self.ClassName=="TextLabel" or self.ClassName=="TextButton") or self.ClassName==k end
    function o:FindFirstChild(name)
        for _,c in ipairs(self.children) do if not c.Destroyed and c.Name==name then return c end end
        return nil
    end
    function o:Destroy()
        if self.Destroyed then return end
        self.Destroyed=true
        for _,c in ipairs(self.children) do c:Destroy() end
    end
    return setmetatable(o,{__newindex=function(t,k,v)
        rawset(t,k,v)
        if k=="Parent" and v then v.children[#v.children+1]=t end
    end})
end
Instance={new=new}
Color3={fromRGB=function(r,g,b)return {r,g,b} end}
UDim={new=function(s,o)return {s,o} end}
UDim2={new=function(xs,xo,ys,yo)return {xs,xo,ys,yo} end}
Enum=setmetatable({}, {__index=function(t,k)local v=setmetatable({}, {__index=function(_,z)return k.."."..z end});rawset(t,k,v);return v end})
local parent=new("Frame")
local s=V.mount(parent,{evidence=sample})
local root=s.root
eq(root.Parent,parent)
eq(root.AutomaticSize,Enum.AutomaticSize.Y)
eq(root.ClipsDescendants,false)
local modes=root:FindFirstChild("Modes")
for i,mode in ipairs({"Off","Auto","Search"}) do
    local cell=modes:FindFirstChild(mode)
    eq(cell.ClassName,"TextLabel")
    eq(cell.Active,false)
    eq(cell.LayoutOrder,i)
    eq(cell.Size[1],1/3)
    eq(cell.Size[2],-4)
end
local toggle=root:FindFirstChild("DetailsToggle")
local details=root:FindFirstChild("Details")
eq(toggle.Visible,true)
eq(toggle.Size[4],42)
eq(details.Visible,false)
eq(toggle.Activated.connected(),true)
toggle.Activated:Fire()
eq(details.Visible,true)
eq(toggle.Text,"Hide diagnostic details")
local oldrow=details:FindFirstChild("Detail1")
eq(oldrow.RichText,false)
eq(oldrow.TextWrapped,true)
eq(oldrow.AutomaticSize,Enum.AutomaticSize.Y)
toggle.Activated:Fire()
eq(details.Visible,false)
toggle.Activated:Fire()
eq(s.set({error="timeout"}),true)
eq(details.Visible,false)
eq(toggle.Active,false)
eq(toggle.Visible,false)
eq(oldrow.Destroyed,true)
eq(root:FindFirstChild("Status").Text,"Request failed")
toggle.Activated:Fire()
eq(details.Visible,false)
eq(s.set({evidence=sample}),true)
eq(toggle.Visible,true)
eq(details.Visible,false)
eq(details:FindFirstChild("Detail1").Text,"Provider: Gemini")
toggle.Activated:Fire()
eq(details.Visible,true)
eq(s.set(nil),true)
eq(root:FindFirstChild("Status").Text,"No evidence checked yet")
eq(toggle.Visible,false)
eq(s.destroy(),true)
eq(root.Destroyed,true)
eq(toggle.Activated.connected(),false)
eq(s.destroy(),false)
eq(s.set({evidence=sample}),false)
local ok=pcall(V.mount,new("Folder"),nil)
eq(ok,false)
print("Pre.7.2 view model + mock GUI: "..n.."/"..n.." PASS")
