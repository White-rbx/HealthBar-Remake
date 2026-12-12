-- Plain UTF-8 draft text + bounded, data-only native formatting spans.
local Formatting = {}
Formatting.MAX_SPANS=128
local styles={Bold=true,Italic=true,Underline=true,Heading1=true,Heading2=true,Heading3=true}
local order={"Heading1","Heading2","Heading3","Bold","Italic","Underline"}
local function boundary(text,i)
    if type(i)~="number" or i%1~=0 or i<1 or i>#text+1 then return false end
    local b=string.byte(text,i)
    return b==nil or b<128 or b>=192
end
function Formatting.range(text,a,b)
    if not boundary(text,a) or not boundary(text,b) then return nil end
    return math.min(a,b),math.max(a,b)
end
function Formatting.copy(marks)
    local out={}
    for _,m in ipairs(marks or {}) do table.insert(out,{start=m.start,finish=m.finish,style=m.style}) end
    return out
end
local function normalize(text,marks)
    local out={}
    for _,style in ipairs(order) do
        local chosen={}
        for _,m in ipairs(marks) do
            if m.style==style and boundary(text,m.start) and boundary(text,m.finish) and m.start<m.finish then
                table.insert(chosen,{start=m.start,finish=m.finish,style=style})
            end
        end
        table.sort(chosen,function(a,b) return a.start<b.start end)
        local current
        for _,m in ipairs(chosen) do
            if current and m.start<=current.finish then current.finish=math.max(current.finish,m.finish)
            else current=m; table.insert(out,current) end
        end
    end
    if #out>Formatting.MAX_SPANS then return nil end
    return out
end
local function subtract(m,a,b,out)
    if m.finish<=a or m.start>=b then table.insert(out,table.clone(m)); return end
    if m.start<a then table.insert(out,{start=m.start,finish=a,style=m.style}) end
    if m.finish>b then table.insert(out,{start=b,finish=m.finish,style=m.style}) end
end
function Formatting.apply(text,marks,style,a,b)
    if style~="Clear" and not styles[style] then return nil,"Unknown formatting action." end
    a,b=Formatting.range(text,a,b)
    if not a then return nil,"Invalid UTF-8 selection." end
    if style:sub(1,7)=="Heading" then
        -- Expand to whole selected lines, not the following line if selection ends at its start.
        local before=text:sub(1,a-1)
        local last=before:match(".*()\n")
        a=(last or 0)+1
        local at=math.max(a,b-1)
        local e=text:find("\n",at,true)
        b=e or #text+1
    elseif a==b and style=="Clear" then a,b=1,#text+1 end
    if a==b then return nil,"Select text to format." end
    local full=false
    for _,m in ipairs(marks or {}) do
        if m.style==style and m.start<=a and m.finish>=b then full=true end
    end
    local out={}
    for _,m in ipairs(marks or {}) do
        if style=="Clear" or m.style==style or (style:sub(1,7)=="Heading" and m.style:sub(1,7)=="Heading") then subtract(m,a,b,out)
        else table.insert(out,table.clone(m)) end
    end
    if style~="Clear" and not full then table.insert(out,{start=a,finish=b,style=style}) end
    local result=normalize(text,out)
    if not result then return nil,"Formatting span budget reached." end
    return result
end
-- Preserve marks on unaffected text; inserted characters inherit a mark only
-- strictly inside it. An explicit range replacement supplies exact boundaries.
function Formatting.replace(old,new,marks,a,b)
    if old==new then return Formatting.copy(marks) end
    if not boundary(old,a) or not boundary(old,b) or a>b then
        local p=0
        while p<math.min(#old,#new) and old:byte(p+1)==new:byte(p+1) do p+=1 end
        while not boundary(old,p+1) or not boundary(new,p+1) do p-=1 end
        local s=0
        while s<math.min(#old-p,#new-p) and old:byte(#old-s)==new:byte(#new-s) do s+=1 end
        while not boundary(old,#old-s+1) or not boundary(new,#new-s+1) do s-=1 end
        a,b=p+1,#old-s+1
    end
    local delta=#new-#old
    local newEnd=b+delta
    local out={}
    for _,m in ipairs(marks or {}) do
        if m.finish<=a then table.insert(out,table.clone(m))
        elseif m.start>=b then table.insert(out,{start=m.start+delta,finish=m.finish+delta,style=m.style})
        elseif m.start<a and m.finish>b then table.insert(out,{start=m.start,finish=m.finish+delta,style=m.style})
        else
            if m.start<a then table.insert(out,{start=m.start,finish=a,style=m.style}) end
            if m.finish>b then table.insert(out,{start=newEnd,finish=m.finish+delta,style=m.style}) end
        end
    end
    return normalize(new,out) or {}
end
local function escape(s)
    return (s:gsub("&","&amp;"):gsub("<","&lt;"):gsub(">","&gt;"):gsub('"',"&quot;"):gsub("'","&apos;"))
end
local tags={
    Bold={"<b>","</b>"}, Italic={"<i>","</i>"}, Underline={"<u>","</u>"},
    Heading1={'<font size="26"><b>',"</b></font>"}, Heading2={'<font size="22"><b>',"</b></font>"},
    Heading3={'<font size="19"><b>',"</b></font>"},
}
function Formatting.render(text,marks)
    if not marks or #marks==0 then return text,false end -- raw text stays literal as in M1
    local clean=normalize(text,marks)
    if not clean or #clean==0 then return text,false end
    local nodes={1,#text+1}
    for _,m in ipairs(clean) do table.insert(nodes,m.start); table.insert(nodes,m.finish) end
    table.sort(nodes)
    local out={}
    for i=1,#nodes-1 do
        local a,b=nodes[i],nodes[i+1]
        if a<b then
            local fragment=escape(text:sub(a,b-1))
            for j=#order,1,-1 do
                local style=order[j]
                for _,m in ipairs(clean) do
                    if m.style==style and m.start<=a and m.finish>=b then
                        local pair=tags[style]; fragment=pair[1]..fragment..pair[2]; break
                    end
                end
            end
            table.insert(out,fragment)
        end
    end
    return table.concat(out),true
end
return Formatting
