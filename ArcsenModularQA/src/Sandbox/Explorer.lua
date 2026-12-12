-- Read-only owned renderer graph or explicitly privacy-checked host snapshot. No game enumeration.
local Meta=if script then require(script.Parent.EngineRegistry) else require("./EngineRegistry")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local Icons=if script then require(script.Parent.Parent.UI.InstanceIcons) else require("../UI/InstanceIcons")
local E={MAX_NODES=500,MAX_DEPTH=12};E.__index=E
local allowed={Visible=true,LayoutOrder=true,BackgroundTransparency=true,Transparency=true,Anchored=true,CanCollide=true,TextSize=true,Width=true,Height=true}
local function name(v)
    if type(v)~="string" or #v>80 or utf8.len(v)==nil or v:find("[%c]") or Attachments.sensitive(v)then return "[redacted]" end;return v
end
local function scalar(v)return type(v)=="boolean" or type(v)=="number" and v==v and math.abs(v)<=1e6 end
local function safeProps(raw)
    local out={};if type(raw)=="table" then for k,v in pairs(raw)do if allowed[k] and scalar(v)then out[k]=v end end end;return out
end
local function safeAttrs(raw)
    local out={};if type(raw)=="table" and table.find({"diagram","chart","scene","control","layout"},raw.ArcsenCategory)then out.ArcsenCategory=raw.ArcsenCategory end; return out
end
function E.new(renderer,root,assets)
    return setmetatable({renderer=renderer,root=root,icons=Icons.new(assets),nodes={},order={},expanded={},peakRows=0,truncated=false},E)
end
function E:clear()table.clear(self.nodes);table.clear(self.order);table.clear(self.expanded);self.truncated=false end
function E:_add(parent,depth,n)
    if #self.order>=E.MAX_NODES or depth>E.MAX_DEPTH then self.truncated=true;return nil end
    local id=#self.order+1;n.id=id;n.parent=parent;n.depth=depth;n.children={};self.nodes[id]=n;self.order[id]=id
    if parent then table.insert(self.nodes[parent].children,id)else self.expanded[id]=true end;return id
end
function E.under(obj,root)
    local n=obj
    for _=1,64 do if n==root then return true end;if not n then return false end;local ok,p=pcall(function()return n.Parent end);if not ok then return false end;n=p end
    return false
end
function E:owned()
    self:clear()
    local function walk(obj,parent,depth)
        if #self.order>=E.MAX_NODES then self.truncated=true;return end
        if not self.renderer.owned[obj] then return end
        local ok,props=pcall(function()
            local out={}
            for k in pairs(allowed)do if k~="Width" and k~="Height" then local success,value=pcall(function()return obj[k]end);if success and scalar(value)then out[k]=value end end end
            local yes,size=pcall(function()return obj.AbsoluteSize end)
            if yes and size then if scalar(size.X)then out.Width=size.X end;if scalar(size.Y)then out.Height=size.Y end end
            return out
        end)
        local attrOk,attr=pcall(function()return obj:GetAttribute("ArcsenCategory")end)
        local n={name=name(obj.Name),class=Meta.classes[obj.ClassName] and obj.ClassName or "Instance",props=ok and props or {},attrs=attrOk and safeAttrs({ArcsenCategory=attr}) or {},ref=obj}
        local id=self:_add(parent,depth,n);if not id then return end
        local good,children=pcall(function()return obj:GetChildren()end)
        if good then for _,child in ipairs(children)do walk(child,id,depth+1)end end
    end
    -- Walk only already known owned objects under the current chat root, never arbitrary game roots.
    local roots={}
    for obj in pairs(self.renderer.owned)do
        local ok,parent=pcall(function()return obj.Parent end)
        if ok and parent and not self.renderer.owned[parent] and E.under(obj,self.root) then table.insert(roots,obj) end
    end
    table.sort(roots,function(a,b)return self.renderer.owned[a]<self.renderer.owned[b]end)
    for _,obj in ipairs(roots)do walk(obj,nil,0) end
    return #self.order
end
function E:snapshot(raw,mode)
    if type(raw)~="table" or raw.privacyChecked~=true or type(raw.roots)~="table" or #raw.roots>8 then return false,"INVALID_SNAPSHOT" end
    -- Stage in a separate explorer; failure leaves previous snapshot intact.
    local tmp=E.new(self.renderer,self.root);local seen={}
    local function walk(v,parent,depth)
        if type(v)~="table" or seen[v] or not Meta.classes[v.class] or type(v.children)~="table" or #v.children>E.MAX_NODES then return false end
        seen[v]=true
        if not parent and (v.class~="Workspace" and (mode~="Workspace & Services" or not table.find({"Lighting","SoundService"},v.class))) then return false end
        -- Only safe public classes; no script, remote, player or account objects.
        local id=tmp:_add(parent,depth,{name=name(v.name),class=v.class,props=safeProps(v.properties),attrs=safeAttrs(v.attributes)})
        if not id then return false end
        for _,child in ipairs(v.children)do if not walk(child,id,depth+1)then return false end end
        return true
    end
    for _,v in ipairs(raw.roots)do if not walk(v,nil,0)then return false,"INVALID_SNAPSHOT" end end
    self.nodes=tmp.nodes;self.order=tmp.order;self.expanded=tmp.expanded;return true
end
function E:rows(query,offset,limit)
    query=type(query)=="string" and query:sub(1,80):lower() or "";limit=math.clamp(limit or 10,1,20);offset=math.max(0,offset or 0)
    local eligible={}
    for _,id in ipairs(self.order)do
        local n=self.nodes[id];local visible=true
        if query~="" then visible=(n.name.." "..n.class):lower():find(query,1,true)~=nil
        else local parent=n.parent;while parent do if not self.expanded[parent]then visible=false;break end;parent=self.nodes[parent].parent end end
        if n.ref and (not self.renderer.owned[n.ref] or not E.under(n.ref,self.root)) then visible=false end
        if visible then table.insert(eligible,id)end
    end
    local rows={};for i=offset+1,math.min(#eligible,offset+limit)do
        local n=self.nodes[eligible[i]];table.insert(rows,{id=n.id,name=n.name,class=n.class,depth=n.depth,children=#n.children,expanded=self.expanded[n.id]==true,icon=Icons.resolve(self.icons,n.class)})
    end
    self.peakRows=math.max(self.peakRows,#rows);return rows,#eligible
end
function E:inspect(id)
    local n=self.nodes[id];if not n or n.ref and (not self.renderer.owned[n.ref] or not E.under(n.ref,self.root))then return nil,"STALE_INSTANCE"end
    return {name=n.name,class=n.class,properties=table.clone(n.props),attributes=table.clone(n.attrs)}
end
function E:toggle(id)if self.nodes[id]then self.expanded[id]=not self.expanded[id];return true end;return false end
return E
