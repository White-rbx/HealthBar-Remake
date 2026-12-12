local Meta=require("../src/Sandbox/EngineRegistry")
local Icons=require("../src/UI/InstanceIcons")
local E=require("../src/Sandbox/Explorer")
local R=require("../src/IntelligentUI/NativeRenderer")
local Cleanup=require("../src/Core/Cleanup")
local Mock=require("./MockNative")
local Arcsen=require("../src/Core/Arcsen")
local pass,fail,peak=0,0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local function get(root,name)if root.Name==name then return root end;for _,o in ipairs(root:GetDescendants())do if o.Name==name then return o end end end
local function fire(root,name)local b=assert(get(root,name),name);b.Activated:Fire();return b end
check("versioned metadata inherits safe class properties, deprecation and bounded autocomplete/cache",function()
 local x=assert(Meta.lookup("TextButton"));eq(x.super,"GuiButton");eq(x.properties.Visible,"boolean");assert(table.find(x.events,"Activated"));assert(x.deprecated.Draggable)
 x.properties.Visible="bad";eq(Meta.lookup("TextButton").properties.Visible,"boolean")
 assert(table.find(Meta.complete("Vis","Frame"),"Visible"));assert(table.find(Meta.complete("Text"),"TextLabel"))
 for k in pairs(Meta.classes)do assert(Meta.lookup(k))end;assert(Meta.cacheSize()<=64);eq(Meta.lookup("Unknown"),nil)
end)
check("class/service icons use original approved references, superclass and bounded default glyph fallback",function()
 local i=Icons.new();assert(Icons.resolve(i,"Workspace").image);local x=Icons.resolve(i,"Part");assert(x.fallback and x.glyph)
 for n=1,100 do assert(Icons.resolve(i,"Unknown"..n).glyph)end;eq(#i.order,64)
end)
check("owned root boundary, protected core excluded, properties do not expose text, callback or private data",function()
 local m=Mock.new();local r=R.new(m.env);local scope=Cleanup.new()
 local root=m.env.Instance.new("Frame");root.Name="Allowed";root.Parent=m.parent
 local outside=r:frame(scope,m.parent,"External",m.env.UDim2.fromOffset(30,30))
 local a=r:label(scope,root,"PublicNode","private text",15);local b=r:label(scope,root,"sk-secret-example","hidden",15)
 local e=E.new(r,root);eq(e:owned(),2);local rows=e:rows("PublicNode",0,10);eq(#rows,1)
 local x=assert(e:inspect(rows[1].id));eq(x.properties.Text,nil);eq(x.properties.Parent,nil);eq(a.Text,"private text")
 for _,id in ipairs(e.order)do assert(e.nodes[id].ref~=outside)end
 scope:destroy();eq(e:inspect(rows[1].id),nil);root:Destroy();eq(m:count(),0);eq(r.live,0);eq(m:instanceCount(),1)
end)
check("large bounded snapshot hierarchy, unloaded search, paging, safe approved attributes, forbidden roots",function()
 local m=Mock.new();local r=R.new(m.env);local e=E.new(r,m.parent)
 local children={};for i=1,150 do children[i]={name="Object"..i,class="Part",properties={Anchored=true,Text="private",Password="blocked"},attributes={ArcsenCategory="scene",UserId=3},children={}}end
 assert(e:snapshot({privacyChecked=true,roots={{class="Workspace",name="Public fixture",children=children}}},"Workspace"))
 local rows,total=e:rows("",0,10);eq(#rows,10);eq(total,151);peak=math.max(peak,e.peakRows)
 rows=e:rows("Object150",0,10);eq(#rows,1);local info=assert(e:inspect(rows[1].id));eq(info.properties.Anchored,true);eq(info.properties.Password,nil);eq(info.attributes.UserId,nil);eq(info.attributes.ArcsenCategory,"scene")
 assert(not e:snapshot({privacyChecked=true,roots={{class="Lighting",name="x",children={}}}},"Workspace"))
 assert(e:snapshot({privacyChecked=true,roots={{class="Lighting",name="Approved lighting",children={}}}},"Workspace & Services"))
 assert(not e:snapshot({privacyChecked=true,roots={{class="Players",name="x",children={}}}},"Workspace & Services"))
end)
check("native owned Explorer review, scope, copy, stale/close and no external access",function()
 local m=Mock.new();local copied;local a=assert(Arcsen._new(m.env,m.parent,{settings={OpenExplorer=true},clipboard={write=function(t)copied=t;return true end}}))
 assert(a:open());assert(a:newChat());assert(a:appendLocalMessage(a.state.activeId,"assistant","Hello\n```arcsen-ui\n{\"version\":1,\"nodes\":[{\"id\":\"text\",\"kind\":\"text\",\"text\":\"Hello\"}]}\n```"))
 local v=a.view;v:toggleSettings();v.settingFields.ExplorerPanel.Activated:Fire();local p=v.toolPanel.root
 fire(p,"ReviewExplorer");fire(p,"ExplorerAllowOnce");assert(get(p,"ExplorerInfo").Text:find("bounded entries"))
 local b
 for _,o in ipairs(p:GetDescendants())do if o.Name:match("^ExplorerRow_%d+$")then b=o;break end end
 assert(b);b.Activated:Fire();fire(p,"ExplorerCopy");assert(copied and not copied:find("Hello"))
 assert(a:setSetting("OpenExplorer",false));assert(get(p,"ExplorerInfo").Text:find("stopped"))
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end)
check("owned camera dependency, explicit review, indicator, presets, revocation and cleanup",function()
 local m=Mock.new();local a=assert(Arcsen._new(m.env,m.parent,{settings={OpenExplorer=true,AllowCam=true}}));assert(a:open());assert(a:newChat())
 local v=a.view;v:toggleSettings();v.settingFields.CameraPanel.Activated:Fire();local p=v.toolPanel.root
 fire(p,"ReviewCamera");fire(p,"StartCamera");assert(get(p,"CameraIndicator").Text:find("ACTIVE CAMERA"));assert(get(p,"Viewport"))
 fire(p,"CameraViewpoint");assert(get(p,"CameraIndicator").Text:find("preset 2"));fire(p,"CameraReset")
 assert(a:setSetting("OpenExplorer",false));eq(get(p,"Viewport"),nil);eq(get(p,"CameraIndicator").Text,"Camera stopped")
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end)
print("METRIC | Explorer materialized rows="..peak)
print("M7C RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
