local Assets=if script then require(script.Parent.MediaAssets) else require("./MediaAssets")
local Player=if script then require(script.Parent.MediaPlayer) else require("./MediaPlayer")
local Native=if script then require(script.Parent.NativeMediaAdapter) else require("./NativeMediaAdapter")
local Geometry=if script then require(script.Parent.Parent.IntelligentUI.CanvasGeometry) else require("../IntelligentUI/CanvasGeometry")
local Drawing=if script then require(script.Parent.DrawingBridge) else require("./DrawingBridge")
local V={}
function V.open(T,v,selectedAudio)
    local p=T.open(v,"MediaPanel","Media and Creator Store metadata");if not p then return false end
    local app=v.app;local s,assets=app.sandbox,app.mediaAssets;local chat=v.state.activeId
    local kind="Audio";local typeButton
    local query=p:field("AssetQuery","");local assetId=p:field("SelectedAssetID",selectedAudio or "")
    local info=p:label("AssetReview","No search reviewed.");local results=p:label("AssetResults","")
    local status=p:label("MediaStatus","Playback unavailable until approved and loaded.")
    local analysis=p:label("AnalysisStatus","Audio analysis unavailable.")
    local adapter=v.options.mediaAdapter or Native.create(v,p)
    local player=Player.new(s,v.env,assets,adapter); app.mediaPlayer=player
    local searchReview,searchGrant,searchPage,playReview,imageToken,imageScope,plotScope,pool,plot
    local repeatCount=0;local expanded=false;local repeating=false
    local function clearImage()if imageScope then imageScope:destroy();imageScope=nil end;if imageToken then status.Text="Image preview closed or revoked."end;imageToken=nil end
    local function stopImage()if imageToken then s:finish(imageToken)end;clearImage()end
    local function drawAnalysis()
        local data=player.analysis
        if not data then analysis.Text="Audio analysis unavailable.";if plot then plot.Visible=false end;return end
        analysis.Text=data.label
        if not plot then
            plotScope=v.renderer:scope(nil)
            local w=math.clamp(v:visualWidth()-10,100,300);local h=80
            plot=v.renderer:frame(plotScope,p.root,"MediaAnalysis",v.env.UDim2.fromOffset(w,h),nil,v.renderer:color("#162333"),0);plot.ClipsDescendants=true;p:place(plot)
            pool={};for i=1,64 do local line=v.renderer:rect(plotScope,plot,"AnalysisLine_"..i,0,0,1,2,v.renderer:color("#6BC5FF"));line.Visible=false;pool[i]=line end
        end
        plot.Visible=true
        local w,h=plot.Size.X.Offset,plot.Size.Y.Offset;local values=data.values;local U=v.env.UDim2
        for i,o in ipairs(pool)do
            local x,y,x2,y2
            if data.kind=="waveform" and i<#values then
                x=(i-1)/(#values-1);x2=i/(#values-1);y=.5-.45*values[i];y2=.5-.45*values[i+1]
            elseif data.kind~="waveform" and i<=#values then
                x=(i-.5)/#values;x2=x;y=.95;y2=.95-.9*values[i]
            end
            o.Visible=x~=nil;if x then local cx,cy,len,angle=Geometry.line(x,y,x2,y2,w,h);o.Position=U.fromOffset(cx-len/2,cy-1);o.Size=U.fromOffset(math.max(.1,len),2);o.Rotation=angle end
        end
    end
    player.changed=function()
        if v.toolPanel~=p then return end
        status.Text=player.state.." · "..string.format("%.1f / %.1f s",player.position,player.duration)..(adapter and adapter.kind=="fixture" and " (fixture)" or "")
        local ok=pcall(drawAnalysis);if not ok then analysis.Text="Visualization budget unavailable.";if plotScope then plotScope:destroy();plotScope=nil;plot=nil;pool=nil end end
        if player.state=="ended" and repeatCount~=0 and not repeating then
            repeating=true
            if repeatCount>0 then repeatCount-=1 end
            if player:control("seek",0) then player:control("play")end;repeating=false
        end
    end
    typeButton=p:button("AssetType","Asset type: Audio",function()
        kind=Assets.TYPES[(table.find(Assets.TYPES,kind)or 1)%#Assets.TYPES+1];typeButton.Text="Asset type: "..kind;return true
    end)
    p:button("MusicQuery","Map music request to search",function()
        local q=Assets.musicQuery(query.Text);if not q then return false,"Use a supported music search phrase."end
        kind="Audio";typeButton.Text="Asset type: Audio";query.Text=q;return true
    end)
    local function reviewSearch(resolve)
        if searchReview then s:decide(searchReview.req.id,"deny")end
        local q=resolve and assetId.Text or query.Text
        local r,why=assets:review(chat,kind,q,resolve);if not r then return false,why end
        searchReview={req=r,kind=kind,query=q,resolve=resolve}
        info.Text="Requested: "..r.url.." · public asset metadata · "..kind.." · "..q.." · GET/host search; no chat content."
        return true
    end
    p:button("ReviewAssetSearch","Review asset search",function()return reviewSearch(false)end)
    p:button("ReviewDecal","Review Decal metadata resolution",function()return reviewSearch(true)end)
    local function search(cursor)
        if not searchReview or searchReview.req.chatId~=v.state.activeId or not searchGrant then return false,"Review first."end
        local a=searchReview
        return assets:start(chat,a.kind,a.query,searchGrant,function(code,data)
            if v.toolPanel~=p then return end
            info.Text=code..(data and data.fixture and " — deterministic fixture" or "")
            searchPage=data
            if data then
                local rows={}
                for _,m in ipairs(data.items)do table.insert(rows,m.id.." · "..m.type.." · "..m.name.." · "..(m.creator or "Creator unavailable").." · "..(m.available and "Available metadata" or "Unavailable").." · "..(m.permission and "Approved metadata" or "Not approved"))end
                results.Text=#rows==0 and "No returned assets."or table.concat(rows,"\n")
            else results.Text=""end
        end,cursor,a.resolve)
    end
    p:button("AllowAssetSearch","Allow for This Chat and search",function()
        if not searchReview then return false,"Review first."end
        local g,why=s:decide(searchReview.req.id,"chat");if not g then return false,why end;searchGrant=g;return search(nil)
    end)
    p:button("AssetNext","Next metadata page",function()if not searchPage or not searchPage.nextCursor then return false,"No next page."end;return search(searchPage.nextCursor)end)
    p:button("AssetCancel","Cancel search",function()assets:cancel();return true end)
    p:button("AssetDeny","Don't Allow",function()if searchReview then s:decide(searchReview.req.id,"deny");searchReview=nil end;return true end)
    p:button("ReviewMedia","Review approved media asset",function()
        if playReview then s:decide(playReview.req.id,"deny")end
        local id=assetId.Text;local r,why
        if kind=="Image" or kind=="Decal" then if not assets:resolve(chat,kind,id)then return false,"Image unavailable or unapproved."end;r,why=s:request(chat,"preview-image",nil,kind.."-"..id)
        else r,why=player:review(chat,kind,id)end
        if not r then return false,why end;playReview={req=r,kind=kind,id=id};status.Text="Requested: "..kind.." "..id.." · local owned preview/playback only. No download.";return true
    end)
    local function image()
        if not imageToken or not s:valid(imageToken) then return false,"Image permission unavailable."end
        if imageScope then imageScope:destroy()end;imageScope=v.renderer:scope(nil)
        local ref=assets:resolve(chat,playReview.kind,playReview.id)
        local metadata=assets:approvedAsset(chat,playReview.kind,playReview.id)
        if metadata and metadata.fixture then status.Text="Fixture image metadata only — no actual asset loaded.";return true end
        if not ref then stopImage();return false,"Unavailable."end
        local w=math.clamp(v:visualWidth()-12,90,expanded and 320 or 180);local root=v.renderer:image(imageScope,p.root,"OwnedMediaImage",ref,"Approved image unavailable",w,expanded and 220 or 120);p:place(root)
        status.Text="Approved direct image reference · native load status shown by fallback.";return true
    end
    p:button("OpenMedia","Allow Once and open",function()
        if not playReview or playReview.req.chatId~=v.state.activeId or playReview.id~=assetId.Text or playReview.kind~=kind then return false,"Review exact asset first."end
        local g,why=s:decide(playReview.req.id,"once");if not g then return false,why end
        stopImage();player:close()
        if kind=="Image" or kind=="Decal" then
            imageToken,why=s:begin(chat,"preview-image",nil,kind.."-"..assetId.Text,g,clearImage);if not imageToken then return false,why end;return image()
        end
        return player:load(chat,kind,assetId.Text,g)
    end)
    p:button("ExpandImage","Expand / shrink image",function()expanded=not expanded;return image()end)
    p:button("MediaPlay","Play",function()return player:control("play")end)
    p:button("MediaPause","Pause",function()return player:control("pause")end)
    p:button("MediaStop","Stop",function()return player:control("stop")end)
    local seek=p:field("MediaSeek","0");p:button("SeekMedia","Seek seconds",function()return player:control("seek",tonumber(seek.Text))end)
    local volume=p:field("MediaVolume","0.5");p:button("VolumeMedia","Apply volume (0–1)",function()return player:control("volume",tonumber(volume.Text))end)
    local speed=p:field("MediaSpeed","1");p:button("SpeedMedia","Apply audio speed (0.5–2)",function()return player:control("speed",tonumber(speed.Text))end)
    p:button("CloseMedia","Close preview / playback",function()stopImage();player:close();return true end)
    local command=p:field("LegacyMusic","")
    p:button("ApplyLegacyMusic","Apply validated /Music command",function()
        local op=Player.legacy(command.Text);if not op then return false,"Unsupported legacy command."end
        if op.op=="select"then kind="Audio";typeButton.Text="Asset type: Audio";assetId.Text=op.id;return true
        elseif op.op=="repeat"then repeatCount=-1;return true elseif op.op=="unrepeat"then repeatCount=0;return true
        elseif op.op=="repeat-count"then repeatCount=op.value;return true
        elseif op.op=="restart"then if not player:control("seek",0)then return false,"Unavailable."end;return player:control("play")
        else return player:control(op.op,op.value)end
    end)
    p.scope:add(function()
        player.changed=nil;player:close();app.mediaPlayer=nil;assets:cancel();stopImage()
        if plotScope then plotScope:destroy()end
        if searchReview then s:decide(searchReview.req.id,"deny")end;if playReview then s:decide(playReview.req.id,"deny")end
    end)
    return true
end
function V.playlists(T,v)
    local p=T.open(v,"PlaylistPanel","Playlists — local data");if not p then return false end
    local store=v.state.playlists;local chat=v.state.activeId
    local title=p:field("PlaylistTitle","");local id=p:field("PlaylistID","");local track=p:field("TrackID","");local index=p:field("TrackIndex","1")
    local summary=p:label("PlaylistList","")
    local function refresh()
        local lines={};for i,key in ipairs(store.order)do if i>40 then break end;local q=store.lists[key];table.insert(lines,key.." · "..q.title.." · "..#q.tracks.." tracks")end
        local q=store.lists[id.Text];if q then for i,t in ipairs(q.tracks)do table.insert(lines,(q.index==i and "▶ "or "")..i..". "..t.title.." · "..t.id)end end
        summary.Text=table.concat(lines,"\n")
    end
    p:button("CreatePlaylist","Create playlist",function()local key,why=store:create(title.Text);if not key then return false,why end;id.Text=key;refresh();return true end)
    p:button("RenamePlaylist","Rename playlist",function()local ok=store:rename(id.Text,title.Text);refresh();return ok,"Invalid playlist."end)
    p:button("AddTrack","Add approved audio track",function()
        local asset=v.app.mediaAssets:approvedAsset(chat,"Audio",track.Text);if not asset then return false,"Track metadata unavailable or unapproved."end
        local ok=store:add(id.Text,asset);refresh();return ok,"Track rejected."
    end)
    p:button("RemoveTrack","Remove track",function()local ok=store:remove(id.Text,tonumber(index.Text));refresh();return ok,"Invalid track."end)
    p:button("MoveTrack","Move selected track earlier",function()local n=tonumber(index.Text);local ok=n and store:move(id.Text,n,n-1);refresh();return ok==true,"Invalid move."end)
    p:button("MoveTrackLater","Move selected track later",function()local n=tonumber(index.Text);local ok=n and store:move(id.Text,n,n+1);refresh();return ok==true,"Invalid move."end)
    local function choose(t)if not t then return false,"No track."end;track.Text=t.id;refresh();return true end
    p:button("SelectTrack","Select track",function()return choose(store:select(id.Text,tonumber(index.Text)))end)
    p:button("PreviousTrack","Previous",function()return choose(store:next(id.Text,-1))end)
    p:button("NextTrack","Next",function()return choose(store:next(id.Text,1))end)
    p:button("RepeatPlaylist","Toggle repeat",function()local q=store.lists[id.Text];if not q then return false,"Invalid playlist."end;q.repeatMode=not q.repeatMode;refresh();return true end)
    p:button("ShufflePlaylist","Toggle shuffle",function()local q=store.lists[id.Text];if not q then return false,"Invalid playlist."end;q.shuffle=not q.shuffle;refresh();return true end)
    p:button("RefreshPlaylists","Refresh",function()refresh();return true end)
    p:button("PlaylistToMedia","Review selected track in Media",function()if not Assets.id(track.Text)then return false,"Select track first."end;v.settingsSearch.Text="";return V.open(T,v,track.Text)end)
    p:label("PlaylistNotice","Selection never starts playback. Review the selected ID in Media for fresh approval.")
    refresh();return true
end
function V.drawing(T,v)
    local p=T.open(v,"DrawingPanel","Drawing Renderer — native fallback");if not p then return false end
    local s=v.app.sandbox;local scope=v.renderer:scope(nil)
    local plan={width=180,height=100,lines={{x=.1,y=.8,x2=.5,y=.2,color="#69B9FF"},{x=.5,y=.2,x2=.9,y=.8,color="#79D9A2"}}}
    local canvas=v.renderer:frame(scope,p.root,"NativeDrawing",v.env.UDim2.fromOffset(plan.width,plan.height),nil,v.renderer:color("#162333"),0);canvas.ClipsDescendants=true;p:place(canvas)
    for _,x in ipairs(plan.lines)do v.renderer:line(scope,canvas,"OwnedLine",x.x,x.y,x.x2,x.y2,plan.width,plan.height,v.renderer:color(x.color),2)end
    local status=p:label("DrawingStatus","Native geometry fallback active.");local review,handle
    p:button("ReviewDrawing","Review optional backend",function()local r,why=s:request(v.state.activeId,"drawing",nil,"drawing-spec-v1");if not r then return false,why end;review=r;return true end)
    p:button("AllowDrawingBackend","Allow Once",function()
        if not review then return false,"Review first."end;local g,why=s:decide(review.id,"once");if not g then return false,why end
        if handle then handle.close()end;handle,why=Drawing.mount(s,v.state.activeId,g,plan,v.options.drawingAdapter)
        status.Text=handle and "Authorized host drawing adapter (native fallback retained)."or "Native fallback retained.";return true
    end)
    p.scope:add(function()if handle then handle.close()end;if review then s:decide(review.id,"deny")end;scope:destroy()end);return true
end
return V
