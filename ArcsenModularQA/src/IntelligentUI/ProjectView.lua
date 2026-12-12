local Projects=if script then require(script.Parent.Projects) else require("./Projects")
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local V={}
function V.open(T,v)
    local p=T.open(v,"ProjectPanel","Saved Projects & Files — local data");if not p then return false end
    local store=v.state.projects;local selected,previewScope,opened,openValues,deleteToken
    local offset=0;local sort,filter="Recent","All";local kind="ui"
    local title=p:field("ProjectTitle","New project");local id=p:field("ProjectID","")
    local query=p:field("ProjectSearch","");local list=p:label("ProjectList","")
    local details=p:label("ProjectDetails","")
    local raw=p:field("ProjectJSON","",140)
    local messageId=p:field("SourceMessageID","");local block=p:field("SourceBlockIndex","1")
    local playlistId=p:field("SourcePlaylistID","")
    local kindButton,sortButton,filterButton
    local function refresh()
        local page,total=store:list(query.Text,sort,filter,offset)
        local lines={};for _,r in ipairs(page)do table.insert(lines,r.id.." · "..r.title.." · "..r.type.." · "..r.size.." bytes")end
        list.Text=(#lines==0 and "No matching projects."or table.concat(lines,"\n")).."\nRows "..#page.." / "..total.." · Serialized project data "..store.bytes.." / "..Projects.MAX_TOTAL.." bytes (not physical disk usage)."
        return total
    end
    local function closePreview()
        if previewScope then previewScope:destroy();previewScope=nil end
        opened=nil;openValues=nil;p.projectMounted=false
        v.renderer:setEducationalVisible(v.opened and not v.settingsOpen and not v.hereOpen)
    end
    local function select(key)
        local r=store.items[key];if not r then return false,"Project not found."end
        selected=key;id.Text=key;title.Text=r.data.title;kind=r.data.type;kindButton.Text="Type: "..kind
        details.Text=key.." · Schema v1 · "..r.data.type.."\nCreated: "..os.date("!%Y-%m-%d %H:%M UTC",r.createdAt).."\nModified: "..os.date("!%Y-%m-%d %H:%M UTC",r.modifiedAt).."\nSerialized bytes: "..r.size
        if r.data.source then details.Text..="\nSource metadata: "..(r.data.source.chatId or r.data.source.url or "local")..(r.data.source.fixture and " (fixture)"or "")end
        return true
    end
    kindButton=p:button("ProjectType","Type: ui",function()kind=Projects.TYPES[(table.find(Projects.TYPES,kind)or 1)%#Projects.TYPES+1];kindButton.Text="Type: "..kind;return true end)
    sortButton=p:button("ProjectSort","Sort: Recent",function()local values={"Recent","Oldest","Name"};sort=values[(table.find(values,sort)or 1)%3+1];sortButton.Text="Sort: "..sort;offset=0;refresh();return true end)
    filterButton=p:button("ProjectFilter","Filter: All",function()local values={"All","ui","illustration","scene","educational","playlist","data"};filter=values[(table.find(values,filter)or 1)%#values+1];filterButton.Text="Filter: "..filter;offset=0;refresh();return true end)
    p:button("FindProjects","Search",function()offset=0;refresh();return true end)
    p:button("PreviousProjects","Previous 10",function()offset=math.max(0,offset-10);refresh();return true end)
    p:button("NextProjects","Next 10",function()local total=refresh();if offset+10<total then offset+=10;refresh()end;return true end)
    p:button("ProjectSelect","Select / details",function()return select(id.Text)end)
    p:button("SaveProjectFromChat","Save validated descriptor from current chat",function()
        local c=v.state:active();if not c then return false,"Select a chat first."end
        local mid=tonumber(messageId.Text);local m
        for i=#c.messages,1,-1 do local candidate=c.messages[i]
            if candidate.role=="assistant"and candidate.visuals and (not mid or candidate.id==mid)then m=candidate;break end end
        if not m then return false,"No validated assistant descriptor found."end
        local index=tonumber(block.Text);if not index or index%1~=0 or index<1 or index>4 then return false,"Invalid block index."end
        local count,seg=0,nil
        for _,x in ipairs(m.visuals.segments)do if x.kind=="descriptor"then count+=1;if count==index then seg=x;break end end end
        if not seg or not seg.raw then return false,"Descriptor unavailable."end
        local key,why=store:save({version=1,type=kind,title=title.Text,descriptor=seg.raw,config={values=table.clone(seg.localState.values)},source={chatId=c.id,messageId=m.id,fixture=m.fixture==true}})
        if not key then return false,why end;select(key);offset=0;refresh();return true
    end)
    p:button("SavePlaylistProject","Save selected local playlist as project",function()
        local q=v.state.playlists.lists[playlistId.Text];if not q then return false,"Playlist not found."end
        local record;for _,r in ipairs(v.state.playlists:export().lists)do if r.id==q.id then record=r;break end end
        local ordinal=tonumber(q.id:match("%d+"))
        local text=assert(Json.encode({version=1,nextId=ordinal,lists={record}}))
        local key,why=store:save({version=1,type="playlist",title=title.Text,descriptor=text});if not key then return false,why end;select(key);refresh();return true
    end)
    local function open()
        local key=id.Text;local data,why=store:open(key);if not data then return false,why end
        closePreview();select(key);opened=key
        previewScope=v.renderer:scope(nil)
        if data.type=="playlist"then
            local q=data.playlist.lists[data.playlist.order[1]]
            local lines={"Saved playlist — fresh playback approval required."}
            for i,t in ipairs(q.tracks)do lines[#lines+1]=i..". "..t.title.." · "..t.id end
            local l=v.renderer:label(previewScope,p.root,"ProjectPlaylist",table.concat(lines,"\n"),15);p:place(l);return true
        end
        local width=math.clamp(v:visualWidth()-15,100,600)
        local ok,root,ctx=pcall(v.renderer.descriptor,v.renderer,previewScope,p.root,data.descriptor,data.localState,width,{noLazy=false})
        if not ok then closePreview();return false,"Project exceeds available renderer budget."end
        p:place(root);openValues=ctx.localState.values;p.projectMounted=true;v.renderer:setEducationalVisible(true);return true
    end
    p:button("OpenProject","Open project",open);p:button("ContinueProject","Continue / reopen without AI",open)
    p:button("CloseProject","Close project preview",function()closePreview();return true end)
    p:button("SaveProjectConfig","Save current local control values",function()
        if opened~=id.Text or not openValues then return false,"Open a declarative project first."end
        local ok,why=store:saveConfig(opened,table.clone(openValues));refresh();return ok,why
    end)
    p:button("RenameProject","Rename project",function()local ok,why=store:rename(id.Text,title.Text);if ok then select(id.Text);refresh()end;return ok,why end)
    p:button("DuplicateProject","Duplicate project",function()local key,why=store:duplicate(id.Text);if not key then return false,why end;select(key);refresh();return true end)
    p:button("ReviewProjectDelete","Review deletion",function()
        deleteToken=store:reviewDelete(id.Text);if not deleteToken then return false,"Project not found."end
        details.Text="Confirm deleting "..id.Text.." only. Original chat and playlists stay unchanged.";return true
    end)
    p:button("ConfirmProjectDelete","Confirm project deletion",function()
        if not deleteToken then return false,"Review first."end
        local target=store.pendingDelete and store.pendingDelete.id;local ok,why=store:delete(deleteToken);deleteToken=nil
        if ok then if opened==target then closePreview()end;details.Text="Project deleted.";refresh()end;return ok,why
    end)
    p:button("ExportProject","Export validated JSON to text",function()local x=store:export(id.Text);if not x then return false,"Project not found."end;raw.Text=x;return true end)
    v:configureClipboard(p:button("CopyProjectJSON","Copy project JSON",function()local x=store:export(id.Text);if not x then return false,"Project not found."end;return T.copy(v,x)end),"write")
    local function import(value)local key,why=store:import(value);if not key then return false,why end;select(key);refresh();return true end
    p:button("ImportProject","Import validated JSON",function()return import(raw.Text)end)
    p:button("ImportProjectFile","Select project JSON via authorized host",function()
        local file=v.options.projectFiles;if type(file)~="table"or file.authorized~=true or type(file.read)~="function"then return false,"Host file selection unavailable."end
        local ok,x=pcall(file.read);if not ok or v.toolPanel~=p then return false,"Selection unavailable or stale."end;return import(x)
    end)
    p:button("ExportProjectFile","Export project to authorized host",function()
        local file=v.options.projectFiles;local x=store:export(id.Text)
        if not x then return false,"Project not found."end
        if type(file)~="table"or file.authorized~=true or file.nonOverwrite~=true or type(file.write)~="function"then return false,"Host file export unavailable."end
        local ok,saved=pcall(file.write,id.Text..".json",x);return ok and saved==true,"Host did not confirm export."
    end)
    p.scope:add(function()closePreview();store.pendingDelete=nil end)
    refresh();return true
end
return V
