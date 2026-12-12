-- Local data-only playlists; saved IDs never convey playback permission.
local Assets=if script then require(script.Parent.MediaAssets) else require("./MediaAssets")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local P={MAX_LISTS=40,MAX_TRACKS=50,MAX_TOTAL_TRACKS=500};P.__index=P
local function title(v)return type(v)=="string" and #v>=1 and #v<=80 and utf8.len(v)~=nil and not v:find("[%c]") and not Attachments.sensitive(v)end
function P.new()return setmetatable({nextId=0,lists={},order={}},P)end
function P:create(name)
    if not title(name) or #self.order>=P.MAX_LISTS then return nil,"PLAYLIST_LIMIT"end
    self.nextId+=1;local id="playlist-"..self.nextId;self.lists[id]={id=id,title=name,tracks={},index=1,repeatMode=false,shuffle=false};table.insert(self.order,id);return id
end
function P:rename(id,name)local p=self.lists[id];if not p or not title(name)then return false end;p.title=name;return true end
function P:add(id,asset)
    local p=self.lists[id];local a=Assets.validate(asset);local total=0;for _,q in pairs(self.lists)do total+=#q.tracks end;if total>=P.MAX_TOTAL_TRACKS then return false end;if not p or not a or a.type~="Audio" or not a.permission or not a.available or #p.tracks>=P.MAX_TRACKS then return false end
    for _,t in ipairs(p.tracks)do if t.id==a.id then return false end end
    table.insert(p.tracks,{id=a.id,title=a.name});return true
end
function P:remove(id,index)local p=self.lists[id];if not p or not p.tracks[index]then return false end;table.remove(p.tracks,index);p.index=math.clamp(p.index,1,math.max(1,#p.tracks));return true end
function P:move(id,index,to)local p=self.lists[id];if not p or not p.tracks[index]or not p.tracks[to]then return false end;local t=table.remove(p.tracks,index);table.insert(p.tracks,to,t);p.index=to;return true end
function P:select(id,index)local p=self.lists[id];if not p or not p.tracks[index]then return nil end;p.index=index;return table.clone(p.tracks[index])end
function P:next(id,dir)
    local p=self.lists[id];if not p or #p.tracks==0 then return nil end
    local n=#p.tracks;local step=dir==-1 and -1 or 1
    local order={};for i=1,n do order[i]=i end
    if p.shuffle then
        local function hash(i)local h=216613;for j=1,#p.tracks[i].id do h=(h*131+p.tracks[i].id:byte(j))%1000003 end;return h end
        table.sort(order,function(a,b)local x,y=hash(a),hash(b);return x==y and a<b or x<y end)
    end
    local at=(table.find(order,p.index)or 1)+step
    if at<1 or at>n then if not p.repeatMode and not p.shuffle then return nil end;at=(at-1)%n+1 end
    return self:select(id,order[at])
end
function P:export()
    local out={version=1,nextId=self.nextId,lists={}}
    for _,id in ipairs(self.order)do local p=self.lists[id];local copy=table.clone(p);copy.tracks={};for i,t in ipairs(p.tracks)do copy.tracks[i]=table.clone(t)end;table.insert(out.lists,copy)end
    return out
end
local function fields(t,allowed)
    if type(t)~="table"then return false end
    for k in pairs(t)do if not allowed[k]then return false end end;return true
end
local function dense(t,max)
    if type(t)~="table"or #t>max then return false end;local n=0
    for k in pairs(t)do if type(k)~="number"or k%1~=0 or k<1 or k>#t then return false end;n+=1 end;return n==#t
end
function P.restore(raw)
    if not fields(raw,{version=true,nextId=true,lists=true}) or raw.version~=1 or type(raw.nextId)~="number" or raw.nextId%1~=0 or raw.nextId<0 or raw.nextId>1e9 or not dense(raw.lists,P.MAX_LISTS) then return nil end
    local p=P.new();p.nextId=raw.nextId;local total=0
    for _,v in ipairs(raw.lists)do
        local n=type(v)=="table" and type(v.id)=="string" and tonumber(v.id:match("^playlist%-([1-9]%d*)$"))
        if not fields(v,{id=true,title=true,tracks=true,index=true,repeatMode=true,shuffle=true})or not n or n<1 or n>p.nextId or p.lists[v.id] or not title(v.title)or not dense(v.tracks,P.MAX_TRACKS)
          or type(v.index)~="number"or v.index%1~=0 or v.index<1 or v.index>math.max(1,#v.tracks)or type(v.repeatMode)~="boolean"or type(v.shuffle)~="boolean"then return nil end
        total+=#v.tracks;if total>P.MAX_TOTAL_TRACKS then return nil end
        local list={id=v.id,title=v.title,tracks={},index=v.index,repeatMode=v.repeatMode,shuffle=v.shuffle};local seen={}
        for _,track in ipairs(v.tracks)do if not fields(track,{id=true,title=true})or not Assets.id(track.id)or not title(track.title)or seen[track.id]then return nil end
            seen[track.id]=true;table.insert(list.tracks,{id=track.id,title=track.title})end
        p.lists[v.id]=list;table.insert(p.order,v.id)
    end;return p
end
return P
