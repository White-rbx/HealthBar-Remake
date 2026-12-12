-- Shared math, inline icons and approved images for both message roles.
local Math=if script then require(script.Parent.Parent.NativeMath.MathLayout) else require("../NativeMath/MathLayout")
local Icons=if script then require(script.Parent.Parent.UI.Icons) else require("../UI/Icons")
local Formatting=if script then require(script.Parent.Parent.UI.Formatting) else require("../UI/Formatting")
local Inline={}
local openers={{open="$$",close="$$",display=true},{open="\\[",close="\\]",display=true},
    {open="\\(",close="\\)"},{open="$",close="$"}}
local function escaped(text,i)
    local count=0; i-=1
    while i>0 and text:sub(i,i)=="\\" do count+=1; i-=1 end
    return count%2==1
end
function Inline.scan(text,assets)
    local output,p,start,special,slashes={},1,1,false,0
    local function flush(finish)
        if finish>start then table.insert(output,{kind="text",start=start,finish=finish,text=text:sub(start,finish-1)}) end
    end
    while p<=#text do
        local token,finish
        if text:sub(p,p+1)=="[[" then
            local e=text:find("]]",p+2,true)
            if e and e-p<=160 then
                local inner=text:sub(p+2,e-1)
                local name=inner:match("^icon:([a-z0-9%-]+)$")
                if name and Icons.resolve(name,assets) then token={kind="icon",name=name}
                else
                    local id,alt=inner:match("^image:([0-9]+)|([^\n]*)$")
                    if id and #alt<=100 and Icons.image(id,assets) then token={kind="image",asset=id,alt=alt} end
                end
                if token then finish=e+2 end
            end
        elseif slashes%2==0 and (text:sub(p,p)=="$" or text:sub(p,p)=="\\") then
            for _,f in ipairs(openers) do
                if text:sub(p,p+#f.open-1)==f.open then
                    local offset=p+#f.open-1
                    local window=text:sub(offset+1,p+2050)
                    local a,b=window:find(f.close,1,true)
                    while a and escaped(text,a+offset) do a,b=window:find(f.close,b+1,true) end
                    if a then a+=offset; b+=offset end
                    if a and a>p+#f.open and a-p<=2050 then
                        local latex=text:sub(p+#f.open,a-1)
                        if f.display or not latex:find("\n",1,true) then
                            local ast=Math.parse(latex)
                            if ast then token={kind="math",ast=ast,display=f.display==true}; finish=b+1 end
                        end
                    end
                    break
                end
            end
        end
        if token then
            flush(p); token.start=p; token.finish=finish; token.raw=text:sub(p,finish-1)
            table.insert(output,token); special=true; p=finish; start=p; slashes=0
            if #output>=64 then break end
        else
            if text:sub(p,p)=="\\" then slashes+=1 else slashes=0 end
            p+=1
        end
    end
    flush(#text+1)
    return output,special
end
function Inline.sliceMarks(marks,a,b)
    local out={}
    for _,m in ipairs(marks or {}) do
        local first,last=math.max(a,m.start),math.min(b,m.finish)
        if first<last then table.insert(out,{style=m.style,start=first-a+1,finish=last-a+1}) end
    end
    return out
end
-- Greedy source-order layout. Coalesce adjacent text runs before native rendering.
-- Logical width in pixels; fallback to original text for excessive flow fragmentation.
-- Keep native shaping and bidi paragraph context intact; a source-order
-- collection of individually laid-out glyphs cannot implement UAX#9.
function Inline.hasRTL(text)
    if type(text)~="string" or utf8.len(text)==nil then return false end
    for _,cp in utf8.codes(text) do
        if (cp>=0x0590 and cp<=0x08FF) or (cp>=0xFB1D and cp<=0xFDFF) or (cp>=0xFE70 and cp<=0xFEFF)
            or (cp>=0x10800 and cp<=0x10FFF) or (cp>=0x1E800 and cp<=0x1EEFF)
            or cp==0x200F or cp==0x061C or (cp>=0x202A and cp<=0x202E) or (cp>=0x2066 and cp<=0x2069) then return true end
    end
    return false
end
function Inline.flow(text,marks,assets,width,measure,baseSize)
    if Inline.hasRTL(text) then return nil,"NATIVE_BIDI" end
    width=math.max(width,60)
    local tokens,special=Inline.scan(text,assets)
    if not special then return nil end
    local lines,line={}, {items={},w=0,h=20,b=15}
    local count=0
    local function nextLine(force)
        if #line.items>0 or force then table.insert(lines,line) end
        line={items={},w=0,h=20,b=15}
    end
    local function add(item)
        count+=1; if count>600 or #lines>200 then error("FLOW_LIMIT",0) end
        if line.w+item.w>width and #line.items>0 then nextLine(false) end
        if item.kind=="text" and #line.items>0 then
            local prev=line.items[#line.items]
            if prev.kind=="text" and prev.finish==item.start then
                prev.finish=item.finish; prev.text..=item.text; prev.w+=item.w
                prev.h=math.max(prev.h,item.h); prev.b=math.max(prev.b,item.b)
                line.w+=item.w; line.h=math.max(line.h,item.h); line.b=math.max(line.b,item.b)
                return
            end
        end
        table.insert(line.items,item); line.w+=item.w; line.h=math.max(line.h,item.h); line.b=math.max(line.b,item.b)
    end
    local function textSize(a,b)
        local size=baseSize or 16
        for _,m in ipairs(Inline.sliceMarks(marks,a,b)) do
            if m.style=="Heading1" then size=math.max(size,26) elseif m.style=="Heading2" then size=math.max(size,22)
            elseif m.style=="Heading3" then size=math.max(size,19) end
        end
        return size
    end
    local function plain(piece,a)
        local b=a+#piece; local size=textSize(a,b)
        local w=measure(piece,size)
        if w<=width then add({kind="text",text=piece,start=a,finish=b,w=w,h=size*1.25,b=size*.95}); return end
        local start=a; local sub=""
        if #piece>8192 then error("FLOW_LIMIT",0) end
        for _,cp in utf8.codes(piece) do
            local ch=utf8.char(cp)
            if #sub>0 and (#sub>=512 or measure(sub..ch,size)>width) then
                add({kind="text",text=sub,start=start,finish=start+#sub,w=measure(sub,size),h=size*1.25,b=size*.95})
                start+=#sub; sub=""
            end
            sub..=ch
        end
        if #sub>0 then add({kind="text",text=sub,start=start,finish=start+#sub,w=math.min(width,measure(sub,size)),h=size*1.25,b=size*.95}) end
    end
    local ok=pcall(function()
        for _,t in ipairs(tokens) do
            if t.kind=="text" then
                local p=1
                while p<=#t.text do
                    local c=t.text:sub(p,p)
                    if c=="\n" then nextLine(true); p+=1
                    else
                        local chunk=t.text:match("^[^%s]+",p) or t.text:match("^[ \t\r]+",p) or c
                        plain(chunk,t.start+p-1); p+=#chunk
                    end
                end
            elseif t.kind=="math" then
                local fs=math.max(t.display and 19 or 16,textSize(t.start,t.finish))
                local b=Math.layout(t.ast,fs,measure)
                local styles={}; for _,m in ipairs(marks or {}) do if m.start<=t.start and m.finish>=t.finish then styles[m.style]=true end end
                local scale=math.min(1,width/math.max(1,b.w))
                if scale<.35 or #b.items>120 then plain(t.raw,t.start)
                else
                    if t.display then nextLine(false) end
                    add({kind="math",box=b,scale=scale,w=b.w*scale,h=b.h*scale,b=b.b*scale,display=t.display,styles=styles})
                    if t.display then nextLine(false) end
                end
            else
                local side=t.kind=="image" and 40 or 20
                add({kind=t.kind,name=t.name,asset=t.asset,alt=t.alt,w=side,h=side,b=side*.8})
            end
        end
        nextLine(false)
    end)
    if not ok then return nil,"FLOW_LIMIT" end
    for _,ln in ipairs(lines) do
        local desc=3; for _,i in ipairs(ln.items) do desc=math.max(desc,i.h-i.b) end
        ln.h=ln.b+desc
        for _,i in ipairs(ln.items) do
            if i.kind=="text" then i.rendered,i.rich=Formatting.render(i.text,Inline.sliceMarks(marks,i.start,i.finish)) end
        end
    end
    return lines
end
return Inline
