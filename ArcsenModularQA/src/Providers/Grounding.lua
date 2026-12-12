-- Provider-returned metadata only; no guessed citations, links opened or HTML interpreted.
local Sandbox=if script then require(script.Parent.Parent.Sandbox.Sandbox) else require("../Sandbox/Sandbox")
local Attachments=if script then require(script.Parent.Parent.Chat.Attachments) else require("../Chat/Attachments")
local G={}
local function text(v,max) return type(v)=="string" and #v<=max and utf8.len(v)~=nil and not v:find("[%c]") and not Attachments.sensitive(v) end
function G.gemini(body,content)
    local candidate=type(body)=="table" and type(body.candidates)=="table" and body.candidates[1]
    local meta=type(candidate)=="table" and candidate.groundingMetadata
    local out={text=content,sources={},suggestions={},supports={}}
    if type(meta)=="table" then
        local chunks=type(meta.groundingChunks)=="table" and meta.groundingChunks or {}
        for i,c in ipairs(chunks)do if i>12 then break end
            if type(c)=="table" and type(c.web)=="table" then table.insert(out.sources,{url=c.web.uri,title=c.web.title,index=i-1}) end
        end
        -- Provider offsets are zero-based UTF-8 bytes within individual parts.
        -- Accept only exact matching spans; never guess offsets or references.
        local parts=candidate.content and candidate.content.parts or {}
        local position,offsets=0,{}
        for i,p in ipairs(parts) do
            if type(p)=="table" and p.thought~=true and type(p.text)=="string" then
                offsets[i-1]={start=position,text=p.text};position+=#p.text
            end
        end
        if position==#content then
            for i,support in ipairs(type(meta.groundingSupports)=="table" and meta.groundingSupports or {}) do
                if i>32 then break end
                local seg=type(support)=="table" and support.segment
                local part=type(seg)=="table" and offsets[seg.partIndex or 0]
                if part then
                    local a,b=seg.startIndex or 0,seg.endIndex
                    if type(a)=="number" and type(b)=="number" and a%1==0 and b%1==0 and a>=0 and b>a and b<=#part.text
                        and type(seg.text)=="string" and part.text:sub(a+1,b)==seg.text and utf8.len(seg.text)~=nil then
                        local ids={};for j,k in ipairs(type(support.groundingChunkIndices)=="table" and support.groundingChunkIndices or {}) do
                            if j>12 then break end;if type(k)=="number" and k%1==0 and k>=0 and k<12 then table.insert(ids,k) end
                        end
                        table.insert(out.supports,{start=part.start+a,finish=part.start+b,text=seg.text,indices=ids})
                    end
                end
            end
        end
        local queries=type(meta.webSearchQueries)=="table" and meta.webSearchQueries or {}
        for i,q in ipairs(queries)do if i>6 then break end;table.insert(out.suggestions,q) end
    end
    return out
end
function G.render(value,limit,fixture)
    if type(value)=="string" then value={text=value} end
    if type(value)~="table" or type(value.text)~="string" or #value.text>limit or utf8.len(value.text)==nil or Attachments.sensitive(value.text) then return nil end
    local result=value.text
    local seen,n,indices={},0,{}
    local sources=type(value.sources)=="table" and value.sources or {}
    local lines={}
    for i,s in ipairs(sources)do
        if i>12 then break end
        local u=type(s)=="table" and Sandbox.url(s.url)
        if u then
            if not seen[u.url] then
                n+=1;seen[u.url]=n
                local title=text(s.title,120) and s.title or u.domain
                table.insert(lines,"["..n.."] "..title.." — "..u.url)
            end
            local index=s.index or i-1
            if type(index)=="number" and index%1==0 and index>=0 and index<12 then indices[index]=seen[u.url] end
        end
    end
    local label=fixture and "Fixture grounding metadata (not live):" or "Provider-returned sources (not independently verified):"
    if #lines==0 then label=fixture and "Fixture — no validated grounding sources returned." or "No validated grounding sources returned." end
    if #result+#label+2>limit then return result end
    local suffix="\n\n"..label
    local accepted=0
    for _,line in ipairs(lines)do if #result+#suffix+#line+1<=limit then suffix..="\n"..line;accepted+=1 else break end end
    -- Do not insert citations into declarative fences. Preserve validated source
    -- list for such messages rather than corrupting JSON or making up mappings.
    if not result:find("```arcsen-ui",1,true) then
        local marks={}
        for i,span in ipairs(type(value.supports)=="table" and value.supports or {}) do
            if i>32 then break end
            local pos=type(span)=="table" and span.finish
            if type(pos)=="number" and pos%1==0 and pos>=1 and pos<=#result and utf8.len(result:sub(1,pos))~=nil and type(span.start)=="number" and span.start%1==0 and span.start>=0 and span.start<pos and type(span.text)=="string" and result:sub(span.start+1,pos)==span.text and utf8.len(span.text)~=nil then
                local ids=marks[pos] or {};marks[pos]=ids
                for j,index in ipairs(type(span.indices)=="table" and span.indices or {}) do
                    if j>12 then break end
                    local id=type(index)=="number" and indices[index]
                    if id and id<=accepted then ids[id]=true end
                end
            end
        end
        local positions={};for pos in pairs(marks) do table.insert(positions,pos) end;table.sort(positions,function(x,y)return x>y end)
        for _,pos in ipairs(positions) do
            local marker="";for id=1,accepted do if marks[pos][id] then marker..=" ["..id.."]" end end
            if #marker>0 and #result+#marker+#suffix<=limit then result=result:sub(1,pos)..marker..result:sub(pos+1) end
        end
    end
    result..=suffix
    local suggest=type(value.suggestions)=="table" and value.suggestions or {}
    for i,s in ipairs(suggest)do if i>6 then break end;if text(s,120) then
        local line="\nProvider search query: "..s;if #result+#line<=limit then result..=line end
    end end
    return result
end
return G
