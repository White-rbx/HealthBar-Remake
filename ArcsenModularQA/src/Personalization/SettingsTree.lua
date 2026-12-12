-- A reusable, data-only registry for stable category/control identifiers.
local Tree={}
Tree.__index=Tree
function Tree.new(expanded,usage)
    return setmetatable({entries={},roots={},expanded=expanded or {},usage=usage or {},serial=0,query=""},Tree)
end
function Tree:addset(id,label,parent,kind,key,keywords)
    if type(id)~="string" or #id>48 or not id:match("^[%w_%-]+$") or self.entries[id] or type(label)~="string"
        or #label>100 or #label==0 or not (kind=="category" or kind=="control") then return false,"INVALID_REGISTRATION" end
    local owner=parent and self.entries[parent]
    if parent and (not owner or owner.kind~="category") then return false,"INVALID_PARENT" end
    if kind=="control" and (type(key)~="string" or #key>48) then return false,"INVALID_KEY" end
    self.serial+=1
    local e={id=id,label=label,parent=parent,kind=kind,key=key,keywords=keywords or "",children={},order=self.serial}
    self.entries[id]=e
    table.insert(owner and owner.children or self.roots,id)
    if kind=="category" and self.expanded[id]==nil then self.expanded[id]=true end
    return true,e
end
function Tree:toggle(id)
    local e=self.entries[id]
    if not e or e.kind~="category" then return false end
    self.expanded[id]=not self.expanded[id]; return true
end
function Tree:use(key) self.usage[key]=math.min(1000000,(self.usage[key] or 0)+1) end
function Tree:search(query)
    if type(query)~="string" or #query>128 or utf8.len(query)==nil then return false end
    self.query=query:lower():match("^%s*(.-)%s*$"); return true
end
function Tree:plan(sortUsage)
    local result={}
    local words={}
    for w in self.query:gmatch("%S+") do table.insert(words,w) end
    -- A fully named multi-word category is an explicit phrase. This disambiguates
    -- sibling editors whose common parent contains both character names.
    local padded=" "..self.query.." "
    for _,entry in pairs(self.entries) do
        local phrase=entry.label:lower()
        if entry.kind=="category" and phrase:find(" ",1,true) and padded:find(" "..phrase.." ",1,true) then
            table.insert(words,phrase)
        end
    end
    local function match(path)
        if #words==0 then return true end
        for _,w in ipairs(words) do if not path:find(w,1,true) then return false end end
        return true
    end
    local function walk(id,ancestors)
        local e=self.entries[id]
        local path=ancestors.." "..e.label:lower().." "..e.keywords:lower()
        local own=match(path)
        local total=e.kind=="control" and (self.usage[e.key] or 0) or 0
        local any=e.kind=="control" and own
        for _,child in ipairs(e.children) do local visible,score=walk(child,path); any=any or visible; total+=score end
        if e.kind=="category" and #words==0 then any=true end
        result[id]={visible=any,expanded=e.kind=="category" and (#words>0 and any or self.expanded[id]==true),score=total}
        return any,total
    end
    for _,id in ipairs(self.roots) do walk(id,"") end
    local function layout(children)
        local sorted=table.clone(children)
        table.sort(sorted,function(a,b)
            if sortUsage and result[a].score~=result[b].score then return result[a].score>result[b].score end
            return self.entries[a].order<self.entries[b].order
        end)
        for i,id in ipairs(sorted) do result[id].order=i; layout(self.entries[id].children) end
    end
    layout(self.roots)
    return result
end
return Tree
