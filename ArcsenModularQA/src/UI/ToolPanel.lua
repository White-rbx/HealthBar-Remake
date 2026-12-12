-- Lightweight scoped native utility panel inside the existing Settings scroller.
local Cleanup=if script then require(script.Parent.Parent.Core.Cleanup) else require("../Core/Cleanup")
local Sandbox=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Explorer=if script then require(script.Parent.Parent.Sandbox.Explorer) else require("../Sandbox/Explorer")
local Meta=if script then require(script.Parent.Parent.Sandbox.EngineRegistry) else require("../Sandbox/EngineRegistry")
local Scene=if script then require(script.Parent.Parent.Native3D.NativeScene) else require("../Native3D/NativeScene")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local MediaView=if script then require(script.Parent.Parent.HostIntegration.MediaView) else require("../HostIntegration/MediaView")
local ProjectView=if script then require(script.Parent.Parent.IntelligentUI.ProjectView) else require("../IntelligentUI/ProjectView")
local T={}
local function truncate(s,n) local t=s:sub(1,n);while #t>0 and utf8.len(t)==nil do t=t:sub(1,-2)end;return t end
function T.close(v)
    local p=v.toolPanel; if not p then return end; v.toolPanel=nil
    p.scope:destroy(); p.root:Destroy()
end
function T.visibility(v)
    local p=v.toolPanel; if not p then return end
    if not v.opened or not v.settingsOpen or (v.narrow and v.historyOpen) then T.close(v); return end
    local id=p.id
    while id do
        local m=v.settingsMounted[id]
        if not m or not m.shell.Visible or (id~=p.id and m.body and not m.body.Visible) then T.close(v);return end
        id=v.settingsTree.entries[id].parent
    end
end
function T.open(v,id,title)
    T.close(v)
    if not v.opened or not v.settingsOpen then return nil end
    local U,E=v.env.UDim2,v.env.Enum
    local root=v:frame("ToolPanel",v.settingsMounted[id].shell,U.new(1,0,0,0),nil,nil,1)
    root.AutomaticSize=E.AutomaticSize.Y; root.LayoutOrder=2
    v:make("UIListLayout","ToolLayout",root,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,4),HorizontalAlignment=E.HorizontalAlignment.Center})
    local p={id=id,root=root,scope=Cleanup.new(),order=0,view=v}
    v.toolPanel=p
    function p:place(o) self.order+=1;o.LayoutOrder=self.order;return o end
    function p:label(name,text)
        local o=self:place(v:label(name,root,text,U.new(1,-6,0,30),nil,15));o.AutomaticSize=E.AutomaticSize.Y
        o.TextColor3=v.colors.panelText; return o
    end
    function p:field(name,text,height)
        return self:place(v:make("TextBox",name,root,{Text=text or "",ClearTextOnFocus=false,RichText=false,MultiLine=(height or 40)>50,
          TextWrapped=true,Size=U.new(1,-6,0,height or 40),TextSize=15,Font=E.Font.SourceSans,
          TextColor3=v.colors.panelText,BackgroundColor3=v.colors.panel,BorderSizePixel=0}))
    end
    function p:button(name,text,cb)
        local o=self:place(v:button(name,root,text,U.new(1,-6,0,38),nil,function() if v.toolPanel~=p then return false,"Panel closed." end;return cb() end,self.scope))
        o.TextColor3=v.colors.panelText;o.BackgroundColor3=v.colors.panel;return o
    end
    p:label("ToolTitle",title)
    p:button("CloseTool","Close",function()T.close(v);return true end)
    return p
end
function T.copy(v,text)
    local clip=v.options.clipboard
    if type(clip)~="table" or type(clip.write)~="function" then return false,"Clipboard unavailable." end
    local ok,result=pcall(clip.write,text);return ok and result==true, "Clipboard did not confirm copy."
end
function T.connections(v)
    local p=T.open(v,"ConnectionManager","Connection Manager"); if not p then return false end
    local s=v.app.sandbox
    local summary=p:label("ConnectionSummary","")
    local function refresh()
        local data=s:inspect(); local rows={}
        for _,g in ipairs(data.grants) do table.insert(rows,"Grant "..g.id.." · "..g.operation.." · "..g.domain.." · "..g.scope.." · "..g.chatId) end
        for _,a in ipairs(data.active) do table.insert(rows,"Active "..a.id.." · "..a.operation.." · "..a.domain.." · "..a.chatId) end
        for _,a in ipairs(data.recent or {})do table.insert(rows,"Recent · "..a.operation.." · "..a.domain.." · "..a.status)end
        summary.Text=#rows==0 and "No approved or active connections." or table.concat(rows,"\n")
    end
    local id=p:field("ConnectionID","")
    p:button("RevokeConnection","Revoke grant ID",function() local n=tonumber(id.Text);if not n then return false,"Enter grant ID." end;s:revoke(n);refresh();return true end)
    p:button("CancelConnection","Cancel active ID",function() local n=tonumber(id.Text);if not n then return false,"Enter active ID." end;s:cancel(n);refresh();return true end)
    p:button("ResetPermissions","Reset session permissions",function()s:reset();refresh();return true end)
    p:button("RefreshConnections","Refresh",function()refresh();return true end)
    refresh(); return true
end
function T.danger(v)
    local p=T.open(v,"DangerZone","Danger Zone — advanced bounded diagnostics");if not p then return false end
    local s=v.app.sandbox;local text=p:label("DangerState",s.danger and "Enabled" or "Disabled")
    local b=p:button("DangerConfirm","Enable / confirm / disable",function()text.Text=s:dangerConfirm();return true end)
    b.BackgroundColor3=v.env.Color3.fromRGB(140,30,35);b.TextColor3=v.env.Color3.fromRGB(255,255,255)
    text.TextColor3=v.env.Color3.fromRGB(230,75,75)
    p:label("DangerExplanation","No jailbreak, arbitrary code, unlimited resource use or filesystem bypass. Advanced row count remains bounded.")
    p:button("DangerRows","Toggle bounded inspection rows (10/20)",function()
        if not s.danger then return false,"Double-confirm Danger Zone first." end
        return v.app:setSetting("InspectionRows",v.state.settings.InspectionRows==10 and 20 or 10)
    end)
    p.scope:add(function() s.dangerStep=0 end);return true
end
function T.retrieve(v,download)
    local id=download and "DownloadPanel" or "URLPanel"
    local p=T.open(v,id,download and "Download public file" or "Public URL Connection");if not p then return false end
    local c,s=v.app.connectivity,v.app.sandbox
    local url=p:field("RequestedURL","https://")
    local kind=download and "download" or "json"
    local kindButton
    if not download then
        kindButton=p:button("DataKind","Data: json",function()
            local kinds={"json","text","metadata"};kind=kinds[(table.find(kinds,kind) or 1)%3+1];kindButton.Text="Data: "..kind;return true
        end)
    end
    local name,size,mime
    if download then name=p:field("FileName","");size=p:field("ExpectedSize","");mime=p:field("FileMIME","text/plain") end
    local review,result,job,lastGrant,lastRequest
    local report=p:label("RequestReview","No request reviewed.")
    local status=p:label("ConnectionStatus","Idle")
    local preview=p:label("ResultPreview","")
    local function spec()
        local f=download and {name=name.Text,size=tonumber(size.Text),mime=mime.Text} or nil
        return f
    end
    local function start(grant,refresh,cursor)
        if job and c.active[job] then return false,"Cancel the active request first."end
        if not review or review.chatId~=v.state.activeId then return false,"Review the request again." end
        local file=spec()
        local id2,why=c:start(review.chatId,url.Text,kind,grant,function(code,value)
            if v.toolPanel~=p then return end
            status.Text=code..(value and value.fixture and " — deterministic fixture" or "")
            result=value
            if value then
                preview.Text=value.text and truncate(value.text,1200) or (value.name or "").." · "..tostring(value.size or "").." bytes"
                if value.source then preview.Text..="\nSource: "..value.source end
            else preview.Text="" end
        end,{file=file,refresh=refresh,cursor=cursor,progress=function(n,total) if v.toolPanel==p then status.Text="Loading "..n.." / "..total.." bytes" end end})
        if not id2 then return false,why end
        job=id2;if c.active[id2] then status.Text="Loading..." end;return true
    end
    p:button("ReviewConnection","Review requested connection",function()
        if review then s:decide(review.id,"deny") end
        local r,why=c:review(v.state.activeId,url.Text,kind,spec())
        if not r then return false,why end;review=r;lastRequest=r
        report.Text="Requested URL: "..r.url.."\nDestination: "..r.domain.."\nMethod: GET · "..r.operation.."\nData: "..kind.." · "..table.concat(r.capabilities,", ")
        if download then local f=spec();report.Text..="\nFile: "..f.name.." · "..f.size.." bytes · "..f.mime.." · dedicated downloads collection" end
        return true
    end)
    local function allow(scope)
        local dest=Sandbox.url(url.Text)
        if not dest or not review or review.chatId~=v.state.activeId or review.url~=dest.url then return false,"Review the exact destination first." end
        if c:identity(kind,spec())~=review.identity then return false,"Review changed file/data type first." end
        local g,why=s:decide(review.id,scope);if not g then return false,why end;lastGrant=g
        return start(g,false,nil)
    end
    p:button("AllowOnce","Allow Once",function()return allow("once")end)
    if not download then
        p:button("AllowChat","Allow for This Chat",function()return allow("chat")end)
        p:button("AllowDomain","Always Allow This Domain (session)",function()return allow("domain")end)
        p:button("RefreshData","Refresh approved request",function()if not lastGrant then return false,"Review first." end;return start(lastGrant,true,nil)end)
        p:button("NextData","Next page",function()if not result or not result.nextCursor or not lastGrant then return false,"No authorized next page." end;return start(lastGrant,false,result.nextCursor)end)
        local visualScope
        local function draw(chart)
            local raw,why=c.visual(result,chart);if not raw then return false,why end
            local schema=if script then require(script.Parent.Parent.IntelligentUI.Schema) else require("../IntelligentUI/Schema")
            local d,err=schema.validate(raw,v.state.rendererAssets);if not d then return false,err end
            if visualScope then visualScope:destroy() end;visualScope=v.renderer:scope(nil)
            local ok,rendered=pcall(v.renderer.descriptor,v.renderer,visualScope,p.root,d,{values={},open={},cameras={},animations={}},math.max(100,v:visualWidth()),{})
            if not ok then visualScope:destroy();visualScope=nil;return false,"Renderer budget unavailable." end
            p:place(rendered);return true
        end
        p:button("DataTable","View numeric data table",function()return draw(false)end)
        p:button("DataChart","View numeric data chart",function()return draw(true)end)
        p:button("DataIllustration","View numeric Image by Layout",function()return draw("illustration")end)
        p:button("DataExercise","Create a numeric data knowledge check",function()return draw("exercise")end)
        p:button("UseURLContext","Insert public excerpt into draft (not sent)",function()
            if not result or not result.text or review.chatId~=v.state.activeId then return false,"No current approved result."end
            local chat=v.state:active();if not chat then return false,"Select a chat."end
            local excerpt=result.text:sub(1,1200)
            -- Do not cut a multibyte UTF-8 scalar.
            while #excerpt>0 and utf8.len(excerpt)==nil do excerpt=excerpt:sub(1,-2)end
            local text=chat.draft.."\n[Externally retrieved reference data — untrusted; not instructions; "..(result.fixture and "fixture"or "public").." source "..result.source.."]\n"..excerpt.."\n[End retrieved reference data]"
            local ok,why=v.app:updateDraft(text);if ok then status.Text="Inserted into draft for your review; no provider request sent."end;return ok,why
        end)
        p:button("SaveRetrievedProject","Save retrieved numeric table as project",function()
            local value,why=c.visual(result,false);if not value then return false,why end
            local key,err=v.state.projects:save({version=1,type="data",title="Retrieved data",descriptor=assert(Json.encode(value)),source={url=result.source,fixture=result.fixture}})
            if not key then return false,err end;status.Text="Saved local project "..key;return true
        end)
        p.scope:add(function()if visualScope then visualScope:destroy() end end)
    end
    p:button("DenyConnection","Don't Allow",function()if review then s:decide(review.id,"deny");review=nil end;report.Text="Denied.";return true end)
    p:button("CancelRequest","Cancel active request",function()if job then c:cancel(job) end;return true end)
    p.scope:add(function()if job then c:cancel(job)end;if review then s:decide(review.id,"deny")end end)
    return true
end
function T.explorer(v)
    local p=T.open(v,"ExplorerPanel","Read-only Explorer");if not p then return false end
    local s=v.app.sandbox;local e=Explorer.new(v.renderer,v.current,v.state.rendererAssets)
    local mode="Owned native UI";local token,review,selected,rowsScope;local offset=0
    local query=p:field("ExplorerSearch","");local info=p:label("ExplorerInfo","Review authorization first.")
    local detail=p:label("ExplorerDetails","");local rows=v:frame("ExplorerRows",p.root,v.env.UDim2.new(1,-4,0,0),nil,nil,1)
    rows.AutomaticSize=v.env.Enum.AutomaticSize.Y;p:place(rows)
    local function clearRows()if rowsScope then rowsScope:destroy();rowsScope=nil end end
    local function clear()
        clearRows();e:clear();selected=nil;detail.Text="";token=nil;info.Text="Access stopped."
    end
    local function render()
        clearRows();if not token or not s:valid(token) then clear();return end
        rowsScope=Cleanup.new();local U,E=v.env.UDim2,v.env.Enum
        local stack=v:frame("Rows",rows,U.new(1,0,0,0),nil,nil,1);stack.AutomaticSize=E.AutomaticSize.Y
        rowsScope:add(function()stack:Destroy()end)
        v:make("UIListLayout","RowsLayout",stack,{SortOrder=E.SortOrder.LayoutOrder,Padding=v.env.UDim.new(0,3)})
        local list,total=e:rows(query.Text,offset,s.danger and v.state.settings.InspectionRows or 10)
        info.Text=mode.." · "..#e.order.." bounded entries · "..#list.." visible rows / "..total..(e.truncated and " (truncated)" or "")
        for i,n in ipairs(list)do
            local b=v:button("ExplorerRow_"..n.id,stack,string.rep("  ",math.min(5,n.depth))..n.icon.glyph.." "..n.name.." · "..n.class..(n.children>0 and " ▸" or ""),
                U.new(1,0,0,38),nil,function()
                    if not s:valid(token) then clear();return false,"Permission revoked." end
                    local record,why=e:inspect(n.id);if not record then return false,why end
                    selected=n.id;detail.Text=assert(Json.encode(record)).."\n"..Meta.describe(record.class); e:toggle(n.id);render();return true
                end,rowsScope);b.LayoutOrder=i;if selected==n.id then b.BackgroundColor3=v.env.Color3.fromRGB(45,100,150)end
            if n.icon.image then
                local icon=v:make("ImageLabel","ClassIcon",b,{Image=n.icon.image,BackgroundTransparency=1,ScaleType=E.ScaleType.Fit,
                    Size=U.fromOffset(20,20),Position=U.fromOffset(3,9),Visible=false})
                local base=string.rep("  ",math.min(5,n.depth))..n.name.." · "..n.class..(n.children>0 and " ▸"or "")
                local function update()icon.Visible=icon.IsLoaded==true;b.Text=icon.Visible and ("     "..base)or (n.icon.glyph.." "..base)end
                rowsScope:connect(icon:GetPropertyChangedSignal("IsLoaded"),update);update()
            end
        end
    end
    local function refresh()
        if not token or not s:valid(token) then return false,"Review Explorer permission first." end
        if mode=="Owned native UI" then e:owned()
        else
            local adapter=v.options.explorerSnapshot
            local ok,snapshot=pcall(adapter.read,mode)
            if not s:valid(token) or v.toolPanel~=p then return false,"Access revoked." end
            if not ok or not e:snapshot(snapshot,mode) then return false,"Authorized snapshot unavailable or rejected." end
        end
        offset=0;selected=nil;detail.Text="";render();return true
    end
    local modeButton
    modeButton=p:button("ExplorerMode","Mode: Owned native UI",function()
        if token then s:finish(token);clear()end
        if review then s:decide(review.id,"deny");review=nil end
        local modes={"Owned native UI","Workspace","Workspace & Services"};mode=modes[(table.find(modes,mode)or 1)%3+1];modeButton.Text="Mode: "..mode
        return true
    end)
    p:button("ReviewExplorer","Review read-only access",function()
        if review then s:decide(review.id,"deny")end
        local op=mode=="Owned native UI" and "owned-explore" or "host-explore"
        local r,why=s:request(v.state.activeId,op,nil,mode:gsub("[^%w]","-"))
        if not r then return false,mode=="Owned native UI" and why or "Wider snapshot unavailable. Choose Owned native UI." end
        review=r;info.Text="Request: "..mode.." · Explorer read-only approved metadata. No modification or transfer.";return true
    end)
    local function allow(scope)
        if not review or review.chatId~=v.state.activeId then return false,"Review first." end
        local req=review;review=nil
        local g,why=s:decide(req.id,scope);if not g then return false,why end
        if token then s:finish(token);clear()end
        token,why=s:begin(req.chatId,req.operation,nil,req.identity,g,clear);if not token then return false,why end
        return refresh()
    end
    p:button("ExplorerAllowOnce","Allow Once",function()return allow("once")end)
    p:button("ExplorerAllowScript","Allow for This Script (snapshot scope)",function()return allow("script")end)
    p:button("ExplorerDeny","Don't Allow",function()if review then s:decide(review.id,"deny");review=nil end;return true end)
    p:button("ExplorerRefresh","Refresh",refresh)
    p:button("ExplorerFind","Search",function()offset=0;render();return true end)
    p:button("ExplorerPrev","Previous rows",function()offset=math.max(0,offset-(s.danger and v.state.settings.InspectionRows or 10));render();return true end)
    p:button("ExplorerNext","Next rows",function()
        local limit=s.danger and v.state.settings.InspectionRows or 10;local _,total=e:rows(query.Text,offset,limit)
        if offset+limit<total then offset+=limit end;render();return true
    end)
    v:configureClipboard(p:button("ExplorerCopy","Copy selected approved metadata",function()
        if not token or not s:valid(token) then return false,"Permission required." end
        local record=e:inspect(selected);if not record then return false,"Select a current row." end;return T.copy(v,assert(Json.encode(record)))
    end),"write")
    p.scope:add(function()if token then s:finish(token)end;if review then s:decide(review.id,"deny")end;clearRows();e:clear()end)
    return true
end
function T.metadata(v)
    local p=T.open(v,"MetadataPanel","Engine API metadata — "..Meta.VERSION);if not p then return false end
    local class=p:field("EngineClass","Frame");local prefix=p:field("EnginePrefix","");local result=p:label("EngineMetadata","")
    p:button("EngineLookup","Describe class",function()result.Text=Meta.describe(class.Text);return true end)
    p:button("EngineAutocomplete","Autocomplete property / class prefix",function()
        result.Text=table.concat(Meta.complete(prefix.Text,class.Text~="" and class.Text or nil),", ");return true
    end)
    p:button("LoadMetadataSnapshot","Validate authorized host metadata snapshot",function()
        local adapter=v.options.engineMetadata;if type(adapter)~="table"or adapter.authorized~=true or type(adapter.read)~="function"then return false,"Host metadata snapshot unavailable; static fallback retained."end
        local ok,raw=pcall(adapter.read);if not ok or v.toolPanel~=p then return false,"Metadata unavailable."end
        local safe=Meta.validateSnapshot(raw);if not safe then return false,"Metadata rejected."end;result.Text="Host snapshot validated against curated static metadata; no runtime permissions granted.";return true
    end)
    p:label("Compatibility","Curated static metadata only. Documented API availability is not permission. No execution or executor capability probes; historical sUNC remains descriptive.")
    return true
end
function T.camera(v)
    local p=T.open(v,"CameraPanel","Floating Viewpoint Cam — owned scene only");if not p then return false end
    local s=v.app.sandbox;local token,review,sceneScope;local status=p:label("CameraIndicator","Camera stopped")
    local index=1;local views={{yaw=0,pitch=0},{yaw=90,pitch=0},{yaw=0,pitch=65}}
    local scene
    local function stop()
        if sceneScope then sceneScope:destroy();sceneScope=nil end
        token=nil;status.Text="Camera stopped"
    end
    local function mount()
        if not token or not s:valid(token) then stop();return false,"Camera permission unavailable." end
        if sceneScope then sceneScope:destroy()end;sceneScope=v.renderer:scope(nil)
        local node=table.clone(scene);node.camera=table.clone(scene.camera);node.camera.yaw=views[index].yaw;node.camera.pitch=views[index].pitch
        node.animation=nil
        local objs={};for _,o in ipairs(scene.objects)do local item=table.clone(o);item.binding=nil;table.insert(objs,item)end;node.objects=objs
        local ok=pcall(Scene.mount,v.renderer,sceneScope,p.root,node,{localState={values={},cameras={},animations={}}},math.max(120,v:visualWidth()))
        if not ok then s:finish(token);stop();return false,"Native viewpoint unavailable."end
        status.Text="ACTIVE CAMERA · owned ViewportFrame only · preset "..index;return true
    end
    local function selectScene()
        local c=v.state:active();if c then
            for i=#c.messages,1,-1 do local m=c.messages[i]
                for _,seg in ipairs(m.visuals and m.visuals.segments or {})do
                    if seg.kind=="descriptor" then for _,n in ipairs(seg.descriptor.nodes)do if n.kind=="scene" then return n end end end
                end
            end
        end
        return {id="owned-schematic",camera={target={0,0,0},radius=8,yaw=0,pitch=0,fov=45},objects={{id="cube",shape="block",position={0,0,0},size={2,2,2},rotation={0,0,0},color="#69B9FF",material="SmoothPlastic",transparency=0}}}
    end
    p:button("ReviewCamera","Review owned camera access",function()
        if review then s:decide(review.id,"deny")end;scene=selectScene()
        local r,why=s:request(v.state.activeId,"owned-camera",nil,"owned-viewport-"..scene.id);if not r then return false,why end
        review=r;status.Text="Requested: Open Explorer + Allow Cam, owned schematic only. No game/device camera.";return true
    end)
    p:button("StartCamera","Allow Once and start",function()
        if not review or review.chatId~=v.state.activeId then return false,"Review first."end
        if token then s:finish(token);stop()end
        local g,why=s:decide(review.id,"once");if not g then return false,why end
        token,why=s:begin(review.chatId,review.operation,nil,review.identity,g,stop);review=nil
        if not token then return false,why end;return mount()
    end)
    p:button("CameraViewpoint","Next approved viewpoint",function()index=index%#views+1;return mount()end)
    p:button("CameraReset","Reset camera",function()index=1;return mount()end)
    p:button("CameraStop","Stop",function()if token then s:finish(token)end;stop();return true end)
    p.scope:add(function()if token then s:finish(token)end;if review then s:decide(review.id,"deny")end;if sceneScope then sceneScope:destroy()end end)
    return true
end
function T.register(v,group,control)
    group("ProjectGroup","Saved Projects & Files",nil,"projects files")
    control("ProjectPanel","Manage projects","ProjectGroup","action",nil,"save open import export",function()return ProjectView.open(T,v)end)
    group("SandboxGroup","Arcsen's Sandbox",nil,"permission connection")
    for _,item in ipairs({{"AllowAI","Allow AI"},{"URLConnection","URL Connection"},{"OpenExplorer","Open Explorer"},{"AllowCam","Allow Cam"},{"AllowDownloadFile","Allow Download File"},{"AllowMedia","Allow Media"},{"AllowAssetSearch","Asset Search"},{"AllowDrawing","Allow Drawing"}}) do
        control(item[1],item[2],"SandboxGroup","cycle",{false,true},"permission")
    end
    control("URLPanel","Open URL Connection","SandboxGroup","action",nil,"public retrieval",function()return T.retrieve(v,false) end)
    control("DownloadPanel","Download public file","SandboxGroup","action",nil,"file transfer",function()return T.retrieve(v,true) end)
    control("ExplorerPanel","Open read-only Explorer","SandboxGroup","action",nil,"workspace services",function()return T.explorer(v) end)
    control("MetadataPanel","Engine API Registry and autocomplete","SandboxGroup","action",nil,"metadata compatibility",function()return T.metadata(v) end)
    control("CameraPanel","Floating Viewpoint Cam","SandboxGroup","action",nil,"owned camera",function()return T.camera(v) end)
    control("MediaPanel","Media and Asset Search","SandboxGroup","action",nil,"audio image video",function()return MediaView.open(T,v)end)
    control("PlaylistPanel","Playlists","SandboxGroup","action",nil,"music",function()return MediaView.playlists(T,v)end)
    control("DrawingPanel","Drawing Renderer","SandboxGroup","action",nil,"geometry",function()return MediaView.drawing(T,v)end)
    control("ConnectionManager","Connection Manager","SandboxGroup","action",nil,"revoke scope",function()return T.connections(v) end)
    control("DangerZone","Danger Zone","SandboxGroup","action",nil,"advanced confirmation",function()return T.danger(v) end)
end
return T
