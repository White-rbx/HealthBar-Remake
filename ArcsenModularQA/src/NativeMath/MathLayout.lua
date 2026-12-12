-- Bounded offline TeX subset. Unsupported syntax returns a literal fallback.
local Math={}
local symbols={
 alpha="α",beta="β",gamma="γ",delta="δ",epsilon="ε",varepsilon="ε",zeta="ζ",eta="η",theta="θ",vartheta="ϑ",
 iota="ι",kappa="κ",lambda="λ",mu="μ",nu="ν",xi="ξ",pi="π",rho="ρ",sigma="σ",tau="τ",upsilon="υ",phi="φ",varphi="ϕ",chi="χ",psi="ψ",omega="ω",
 Gamma="Γ",Delta="Δ",Theta="Θ",Lambda="Λ",Xi="Ξ",Pi="Π",Sigma="Σ",Phi="Φ",Psi="Ψ",Omega="Ω",
 times="×",cdot="·",div="÷",pm="±",mp="∓",le="≤",leq="≤",ge="≥",geq="≥",neq="≠",approx="≈",equiv="≡",
 infty="∞",partial="∂",nabla="∇",sum="∑",int="∫",iint="∬",prod="∏",lim="lim",sin="sin",cos="cos",tan="tan",log="log",ln="ln",
 ["in"]="∈",notin="∉",subset="⊂",cup="∪",cap="∩",rightarrow="→",leftarrow="←",to="→",forall="∀",exists="∃",
 ldots="…",cdots="⋯",dots="…",circ="∘",degree="°",lbrace="{",rbrace="}",langle="⟨",rangle="⟩",
}
function Math.parse(source)
    if type(source)~="string" or #source>2048 or utf8.len(source)==nil then return nil,"MATH_LIMIT" end
    local count=0
    local function fail() error("MATH_UNSUPPORTED",0) end
    local function node(v) count+=1; if count>256 then fail() end; return v end
    local parseString
    function parseString(text,baseDepth)
        local p,n=1,#text
        local function skip() while p<=n and text:sub(p,p):match("%s") do p+=1 end end
        local function command()
            p+=1; local c=text:match("^([%a]+)",p)
            if c then p+=#c; return c end
            local c2=text:sub(p,p); p+=1; return c2
        end
        local expr,atom,group
        function group(depth)
            skip(); if text:sub(p,p)=="{" then p+=1; local row=expr(depth+1,"}"); if text:sub(p,p)~="}" then fail() end; p+=1; return row end
            return atom(depth+1)
        end
        local function matrix(kind,depth)
            if depth>9 then fail() end
            local marker="\\end{"..kind.."}"
            local a,b=text:find(marker,p,true); if not a then fail() end
            local content=text:sub(p,a-1); p=b+1
            if content:find("\\begin",1,true) then fail() end
            local rows,row,cell={}, {}, {}
            local q,brace=1,0
            local function finishCell()
                local value=table.concat(cell); cell={}
                table.insert(row,parseString(value,depth+1)); if #row>8 then fail() end
            end
            local function finishRow()
                finishCell(); table.insert(rows,row); row={}; if #rows>8 then fail() end
            end
            while q<=#content do
                local c=content:sub(q,q)
                if c=="{" then brace+=1 elseif c=="}" then brace-=1 end
                if brace==0 and c=="&" then finishCell(); q+=1
                elseif brace==0 and content:sub(q,q+1)=="\\\\" then finishRow(); q+=2
                else table.insert(cell,c); q+=1 end
            end
            if brace~=0 then fail() end; finishRow()
            local width=#rows[1]; for _,r in ipairs(rows) do if #r~=width then fail() end end
            return node({kind="matrix",rows=rows,bracket=kind=="pmatrix" and "()" or (kind=="bmatrix" and "[]" or "")})
        end
        function atom(depth)
            if depth>10 then fail() end
            skip(); local c=text:sub(p,p)
            if c=="" or c=="}" or c=="^" or c=="_" then fail() end
            if c=="{" then return group(depth) end
            if c=="\\" then
                local cmd=command()
                if cmd=="frac" or cmd=="dfrac" or cmd=="tfrac" then return node({kind="fraction",top=group(depth),bottom=group(depth)}) end
                if cmd=="sqrt" then if text:sub(p,p)=="[" then fail() end; return node({kind="root",body=group(depth)}) end
                if cmd=="begin" then
                    local kind=text:match("^{([%a]+)}",p)
                    if not kind or not ({matrix=true,pmatrix=true,bmatrix=true,aligned=true,gathered=true})[kind] then fail() end
                    p+=#kind+2; return matrix(kind,depth)
                end
                if cmd=="left" or cmd=="right" then
                    skip(); if text:sub(p,p)=="." then p+=1; return node({kind="text",text=""}) end
                    return atom(depth+1)
                end
                if cmd=="text" or cmd=="mathrm" or cmd=="mathbf" then return group(depth) end
                if cmd=="," or cmd==";" or cmd=="!" or cmd==" " or cmd=="quad" or cmd=="qquad" then
                    return node({kind="text",text=cmd=="!" and "" or " "})
                end
                if cmd=="{" or cmd=="}" or cmd=="|" or cmd=="%" or cmd=="$" then return node({kind="text",text=cmd}) end
                if symbols[cmd] then return node({kind="text",text=symbols[cmd],large=cmd=="sum" or cmd=="int" or cmd=="prod" or cmd=="iint"}) end
                fail()
            end
            local b=text:byte(p); local len=b<128 and 1 or (b<224 and 2 or (b<240 and 3 or 4))
            local part=text:sub(p,p+len-1); p+=len
            -- Group consecutive ASCII letters/digits for fewer native labels.
            if part:match("^[%w]$") then
                local tail=text:match("^([%w]+)",p) or ""; part..=tail; p+=#tail
            end
            return node({kind="text",text=part})
        end
        function expr(depth,stop)
            if depth>10 then fail() end
            local lines,items={},{}
            while p<=n do
                skip(); local c=text:sub(p,p); if c=="" or c==stop then break end
                if text:sub(p,p+1)=="\\\\" then
                    p+=2; table.insert(lines,node({kind="row",items=items})); items={}
                else
                    local a=atom(depth)
                    local sup,sub
                    skip()
                    while text:sub(p,p)=="^" or text:sub(p,p)=="_" do
                        local op=text:sub(p,p); p+=1
                        if op=="^" then if sup then fail() end; sup=group(depth) else if sub then fail() end; sub=group(depth) end
                        skip()
                    end
                    if sup or sub then a=node({kind="script",base=a,sup=sup,sub=sub}) end
                    table.insert(items,a)
                end
            end
            local row=node({kind="row",items=items})
            if #lines==0 then return row end
            table.insert(lines,row); return node({kind="lines",rows=lines})
        end
        local value=expr(baseDepth,nil); skip(); if p<=n then fail() end; return value
    end
    local ok,ast=pcall(parseString,source,1)
    if not ok then return nil,"MATH_UNSUPPORTED" end
    return ast
end
-- Layout tree becomes text and line primitives with explicit baselines.
function Math.layout(ast,font,measure)
    local function measured(text,size)
        if measure then return math.max(0,measure(text,size)) end
        return (utf8.len(text) or #text)*size*.6
    end
    local function layout(n,size)
        size=math.max(9,size)
        local function txt(text,s)
            return {w=measured(text,s)+1,h=s*1.22,b=s*.92,items={{kind="text",text=text,x=0,y=0,w=measured(text,s)+1,h=s*1.22,size=s}}}
        end
        local function put(out,b,x,y)
            for _,p in ipairs(b.items) do local v=table.clone(p); v.x+=x; v.y+=y; table.insert(out.items,v) end
        end
        if n.kind=="text" then return txt(n.text,n.large and size*1.35 or size)
        elseif n.kind=="row" then
            local boxes,w,base,descent={},0,0,0
            for _,child in ipairs(n.items) do local b=layout(child,size); table.insert(boxes,b); w+=b.w; base=math.max(base,b.b); descent=math.max(descent,b.h-b.b) end
            local out={w=w,h=math.max(size,base+descent),b=base,items={}}; local x=0
            for _,b in ipairs(boxes) do put(out,b,x,base-b.b); x+=b.w end
            return out
        elseif n.kind=="fraction" then
            local top,bottom=layout(n.top,size*.82),layout(n.bottom,size*.82)
            local w=math.max(top.w,bottom.w)+6; local split=top.h+3
            local out={w=w,h=top.h+bottom.h+7,b=split+bottom.b*.45,items={}}
            put(out,top,(w-top.w)/2,0); put(out,bottom,(w-bottom.w)/2,split+3)
            table.insert(out.items,{kind="line",x=1,y=split,w=w-2,h=1})
            return out
        elseif n.kind=="root" then
            local body=layout(n.body,size); local radical=txt("√",math.max(size,body.h*.8))
            local out={w=radical.w+body.w+2,h=math.max(radical.h,body.h+3),b=body.b+3,items={}}
            put(out,radical,0,math.max(0,out.h-radical.h)); put(out,body,radical.w,3)
            table.insert(out.items,{kind="line",x=radical.w,y=1,w=body.w+1,h=1}); return out
        elseif n.kind=="script" then
            local base=layout(n.base,size); local sup=n.sup and layout(n.sup,size*.66); local sub=n.sub and layout(n.sub,size*.66)
            local upper=sup and math.max(0,sup.h-base.b*.35) or 0
            local lower=sub and math.max(0,sub.h-base.h+base.b*.55) or 0
            local out={w=base.w+math.max(sup and sup.w or 0,sub and sub.w or 0),h=base.h+upper+lower,b=base.b+upper,items={}}
            put(out,base,0,upper)
            if sup then put(out,sup,base.w,0) end
            if sub then put(out,sub,base.w,math.max(upper+base.b*.72,out.h-sub.h)) end
            return out
        elseif n.kind=="matrix" or n.kind=="lines" then
            local rows=n.kind=="matrix" and n.rows or {}; if n.kind=="lines" then for _,r in ipairs(n.rows) do table.insert(rows,{r}) end end
            local widths,heights,boxes={}, {}, {}
            for i,row in ipairs(rows) do
                boxes[i]={}; local h=0
                for j,v in ipairs(row) do local b=layout(v,size*.9); boxes[i][j]=b; widths[j]=math.max(widths[j] or 0,b.w); h=math.max(h,b.h) end
                heights[i]=h+4
            end
            local w,h=0,0; for _,v in ipairs(widths) do w+=v+8 end; for _,v in ipairs(heights) do h+=v end
            local bracket=n.bracket and n.bracket~=""; local edge=bracket and 13 or 0
            local out={w=w+edge*2,h=h,b=h*.55,items={}}; local y=0
            for i,row in ipairs(boxes) do
                local x=edge
                for j,b in ipairs(row) do put(out,b,x+(widths[j]-b.w)/2,y+(heights[i]-b.h)/2); x+=widths[j]+8 end
                y+=heights[i]
            end
            if bracket then
                table.insert(out.items,{kind="text",text=n.bracket:sub(1,1),x=0,y=0,w=edge,h=h,size=size,scaled=true})
                table.insert(out.items,{kind="text",text=n.bracket:sub(2,2),x=w+edge,y=0,w=edge,h=h,size=size,scaled=true})
            end
            return out
        end
        return txt("?",size)
    end
    return layout(ast,font or 18)
end
return Math
