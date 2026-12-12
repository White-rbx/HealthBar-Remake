local Projects=require("../src/IntelligentUI/Projects")
local State=require("../src/Core/State")
local P=require("../src/HostIntegration/Playlists")
local Json=require("../src/Core/Json")
local Persistence=require("../src/Core/Persistence")
local Arcsen=require("../src/Core/Arcsen")
local Mock=require("./MockNative")
local Fixture=require("../src/QA/FixtureProvider")
local A=require("../src/Animation/AnimationRegistry")
local Schema=require("../src/IntelligentUI/Schema")
local pass,fail,peakRows,peakRenderer=0,0,0,0
local function check(n,f)local ok,e=pcall(f);if ok then pass+=1;print("PASS | "..n)else fail+=1;print("FAIL | "..n.." | "..tostring(e))end end
local function eq(a,b)assert(a==b,tostring(a).." ~= "..tostring(b))end
local function get(root,name)if root.Name==name then return root end;for _,o in ipairs(root:GetDescendants())do if o.Name==name then return o end end end
local function fire(root,name)local b=assert(get(root,name),name);b.Activated:Fire();return b end
local function raw(nodes,state)return assert(Json.encode({version=1,nodes=Json.array(nodes),state=state}))end
local text=raw({{id="t",kind="text",text="Saved fixture"},{id="toggle",kind="toggle",label="Show",bind="yes"}},{yes=false})
local illustration=raw({{id="i",kind="illustration",title="Figure",width=180,height=100,shapes=Json.array({{kind="rect",x=.1,y=.1,w=.5,h=.5,color="#FFFFFF"}})}})
local scene=raw({{id="s",kind="scene",title="Scene",camera={target=Json.array({0,0,0}),radius=8},objects=Json.array({{id="cube",shape="block",position=Json.array({0,0,0}),size=Json.array({1,1,1}),rotation=Json.array({0,0,0})}})}})
local education=raw({{id="p",kind="physics-simulation",scenario="pendulum"}})
local data=raw({{id="d",kind="chart",chart="bar",title="Data",points=Json.array({{label="A",value=1}})}})
local function save(p,kind,content,name)return assert(p:save({version=1,type=kind,title=name or "Project",descriptor=content}))end
check("project save/open every declarative type and playlist; stable IDs and no runtime handles",function()
 local p=Projects.new(function()return 100 end)
 local ids={}
 for _,pair in ipairs({{"ui",text},{"illustration",illustration},{"scene",scene},{"educational",education},{"data",data}})do
  local id=save(p,pair[1],pair[2]);table.insert(ids,id);eq(p:open(id).type,pair[1]);assert(p.items[id].size>0)
 end
 local playlist=P.new();local id=assert(playlist:create("Playlist"));assert(playlist:add(id,{id="123",type="Audio",name="Fixture",permission=true,available=true}))
 local pid=save(p,"playlist",assert(Json.encode(playlist:export())));eq(p:open(pid).playlist.lists[id].tracks[1].id,"123")
 eq(pid,"project-6");eq(p.nextId,6);eq(p.items[ids[1]].createdAt,100)
end)
check("rename, duplicate, local configuration updates, confirmed deletion and stable high-watermark",function()
 local now=100;local p=Projects.new(function()return now end);local a=save(p,"ui",text,"Alpha")
 now=200;assert(p:rename(a,"Beta"));eq(p.items[a].createdAt,100);eq(p.items[a].modifiedAt,200)
 assert(p:saveConfig(a,{yes=true}));eq(p:open(a).localState.values.yes,true);assert(not p:saveConfig(a,{yes="wrong"}))
 local b=assert(p:duplicate(a));eq(b,"project-2");eq(p:open(b).localState.values.yes,true)
 assert(not p:delete(1));local token=assert(p:reviewDelete(a));assert(p:delete(token));eq(p.items[a],nil)
 eq(save(p,"ui",text),"project-3")
end)
check("bounded project paging/search/sort/filter across all unloaded items",function()
 local p=Projects.new(function()return 100 end)
 for i=1,23 do save(p,"ui",text,"Lesson "..string.format("%02d",i))end
 save(p,"educational",education,"Other lesson")
 local rows,total=p:list("", "Name","ui",0);eq(total,23);eq(#rows,10);eq(rows[1].title,"Lesson 01");peakRows=math.max(peakRows,#rows)
 rows,total=p:list("Lesson 23","Name","ui",0);eq(#rows,1);eq(rows[1].title,"Lesson 23")
 rows,total=p:list("","Recent","educational",0);eq(total,1)
end)
check("validated import/export round trip, malformed atomicity, credentials/unsafe config/unknown fields rejected",function()
 local p=Projects.new(function()return 150 end);local id=save(p,"ui",text);local encoded=p:export(id);local b=assert(p:import(encoded));eq(p:export(b),encoded)
 local before=p.bytes;local count=#p.order
 for _,bad in ipairs({"{}",'{"version":2}',string.rep("x",Projects.MAX_ITEM+1),
    assert(Json.encode({version=1,type="ui",title="Unsafe",descriptor=text,token="private"})),
    assert(Json.encode({version=1,type="ui",title="Unsafe",descriptor=raw({{id="x",kind="text",text="password: abc"}})})),
    assert(Json.encode({version=1,type="ui",title="Unsafe",descriptor=raw({{id="x",kind="script",code="print(1)"}})})),
    assert(Json.encode({version=1,type="scene",title="Wrong kind",descriptor=text}))})do assert(not p:import(bad))end
 eq(p.bytes,before);eq(#p.order,count);eq(p:export(id),encoded)
end)
check("snapshot migration and projects independent from chats; imported assets never auto-load",function()
 local state=State.new();local id=save(state.projects,"ui",text);assert(state:newChat());state.chats[state.activeId]=nil;state.activeId=nil;state.order={}
 local bundle=assert(Persistence.serialize(state));local restored=assert(Persistence.restore(bundle));eq(restored.projects.items[id].data.descriptor,text)
 bundle.projects=nil;bundle.projectNextId=nil;local older=assert(Persistence.restore(bundle));eq(#older.projects.order,0)
 local assets={images={["123"]=true},overrides={}};local p=Projects.new(nil,assets)
 local img=raw({{id="img",kind="image",asset="123",alt="Image",height=80}})
 local key=save(p,"ui",img);eq(p:open(key).descriptor.nodes[1].kind,"text")
 local q=Projects.new();assert(not q:import(p:export(key)))
end)
check("native project UI saves original descriptor, reopens/continue without provider, config and chat independence",function()
 local m=Mock.new();local fixture=Fixture.new();local a=assert(Arcsen._new(m.env,m.parent,{provider=fixture.config}));assert(a:open());assert(a:newChat())
 local chat=a.state.activeId;assert(a:appendLocalMessage(chat,"assistant","Fixture\n```arcsen-ui\n"..text.."\n```"))
 local v=a.view;v:toggleSettings();v.settingFields.ProjectPanel.Activated:Fire();local root=v.toolPanel.root
 get(root,"ProjectTitle").Text="Saved UI";fire(root,"SaveProjectFromChat");local key=get(root,"ProjectID").Text;eq(key,"project-1")
 fire(root,"OpenProject");assert(get(root,"Node_toggle"));get(root,"Node_toggle"):FindFirstChild("Control").Activated:Fire();fire(root,"SaveProjectConfig")
 eq(a.state.projects:open(key).localState.values.yes,true);fire(root,"ContinueProject");eq(#fixture.calls,0)
 fire(root,"ExportProject");assert(#get(root,"ProjectJSON").Text>0);fire(root,"ImportProject");eq(#a.state.projects.order,2)
 fire(root,"ReviewProjectDelete");fire(root,"ConfirmProjectDelete");eq(#a.state.projects.order,1);assert(a.state.chats[chat])
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1);eq(v.renderer.live,0)
end)
check("educational project opens lazy, user play, navigation closes jobs while Mascot/Pet remains intact",function()
 local m=Mock.new();local a=assert(Arcsen._new(m.env,m.parent,{settings={MascotEnabled=true,PetEnabled=true}}));assert(a:open());local mascot=a.view.characters.mascot
 assert(a:newChat());local key=save(a.state.projects,"educational",education);local v=a.view
 v:toggleSettings();v.settingFields.ProjectPanel.Activated:Fire();local root=v.toolPanel.root;get(root,"ProjectID").Text=key;fire(root,"OpenProject")
 local n=assert(get(root,"Node_p"));eq(get(n,"PhysicsCanvas"),nil);fire(n,"LazyToggle");fire(n,"SimPlay");eq(v.renderer.educationActive,1)
 local before=m:createdCount();for _=1,10 do m:advance(.1)end;eq(m:createdCount(),before)
 peakRenderer=math.max(peakRenderer,v.renderer.peak);assert(a:newChat());eq(v.renderer.educationActive,0);eq(v.toolPanel,nil);eq(v.characters.mascot,mascot)
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0);eq(m:instanceCount(),1)
end)
check("host project file adapter explicit import/export, no overwrite, no inherited grants",function()
 local m=Mock.new();local p=Projects.new();local key=save(p,"ui",text);local exported;local a=assert(Arcsen._new(m.env,m.parent,{projectFiles={authorized=true,nonOverwrite=true,read=function()return p:export(key)end,write=function(name,x)exported={name,x};return true end}}))
 assert(a:open());local v=a.view;v:toggleSettings();v.settingFields.ProjectPanel.Activated:Fire();local root=v.toolPanel.root
 fire(root,"ImportProjectFile");eq(#a.state.projects.order,1);eq(next(a.sandbox.grants),nil);fire(root,"ExportProjectFile");eq(exported[1],"project-1.json");assert(exported[2])
 a:destroy();m:drain();eq(m:count(),0);eq(m:timerCount(),0)
end)
print("METRIC | Project listing rows="..peakRows.."; project renderer fixture peak="..peakRenderer)
print("M7E RESULT: "..pass.." PASS / "..fail.." FAIL");assert(fail==0)
