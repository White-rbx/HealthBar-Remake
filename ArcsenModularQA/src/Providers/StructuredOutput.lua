-- Bounded, versioned provider envelope. The existing Schema/VisualData pipeline
-- remains authoritative for every declarative descriptor and approved asset.
local Json=if script then require(script.Parent.Parent.Core.Json) else require("../Core/Json")
local S={VERSION="arcsen-v1",MAX_PARTS=12,MAX_DESCRIPTORS=4,MAX_DESCRIPTOR_BYTES=24576}
S.INSTRUCTION='Return one JSON object {"version":"arcsen-v1","parts":[{"kind":"text","content":"prose"},{"kind":"descriptor","content":"escaped JSON descriptor object"}]}. Preserve order; no Markdown fences inside parts. Descriptor content is a JSON string encoding renderer schema version 1. Use text alone if no diagram is useful. Max 12 parts and 4 descriptors. Never execute code.'
function S.schema(format)
    if format~="openai-chat" and format~="gemini-generate" then return nil end
    local part={type="object",properties={kind={type="string",enum={"text","descriptor"}},content={type="string"}},required={"kind","content"},additionalProperties=false}
    return {type="object",properties={version={type="string",enum={S.VERSION}},parts={type="array",items=part}},required={"version","parts"},additionalProperties=false}
end
function S.apply(format,body)
    local schema=S.schema(format)
    if not schema then return false end
    if format=="openai-chat" then
        body.response_format={type="json_schema",json_schema={name="arcsen_response_v1",strict=true,schema=schema}}
    else
        -- Current generateContent REST TextResponseFormat. Not the Interactions
        -- API, OpenAI compatibility endpoint or deprecated responseSchema field.
        body.generationConfig.responseFormat={text={mimeType="APPLICATION_JSON",schema=schema}}
    end
    return true
end
local function object(v,keys)
    if type(v)~="table" or v==Json.null or Json.isArray(v) then return false end
    for k in pairs(v) do if not keys[k] then return false end end
    return true
end
function S.extract(raw,limit)
    if type(raw)~="string" or type(limit)~="number" or #raw>limit or #raw>32768 or utf8.len(raw)==nil then return nil,"INVALID_RESPONSE" end
    local value=Json.decode(raw,131072)
    if value==nil then return nil,"STRUCTURED_JSON" end
    if not object(value,{version=true,parts=true}) or value.version~=S.VERSION or not Json.isArray(value.parts) or #value.parts<1 or #value.parts>S.MAX_PARTS then return nil,"STRUCTURED_MISMATCH" end
    local parts,bytes,descriptors={},0,0
    for _,part in ipairs(value.parts) do
        if not object(part,{kind=true,content=true}) or type(part.content)~="string" or utf8.len(part.content)==nil or part.content:find("[%z\1-\8\11\12\14-\31\127]") then return nil,"STRUCTURED_MISMATCH" end
        local out
        if part.kind=="text" then
            -- Prevent a prose segment from escaping into the descriptor channel.
            if part.content:find("arcsen-ui",1,true) and part.content:find("```",1,true) then return nil,"STRUCTURED_MISMATCH" end
            out=part.content
        elseif part.kind=="descriptor" then
            descriptors+=1
            if descriptors>S.MAX_DESCRIPTORS then return nil,"STRUCTURED_MISMATCH" end
            local rawDescriptor=part.content
            local parsed=#rawDescriptor<=S.MAX_DESCRIPTOR_BYTES and Json.decode(rawDescriptor)
            if parsed==nil or parsed==false or type(parsed)~="table" or parsed==Json.null or Json.isArray(parsed) then
                out="[Visual unavailable: invalid descriptor JSON]"
            else
                -- Canonical serialization prevents fence breakout. Schema.decode,
                -- using current approved assets, independently validates this
                -- object and recovers individual invalid nodes when it mounts.
                local encoded=Json.encode(parsed)
                if not encoded or #encoded>S.MAX_DESCRIPTOR_BYTES then out="[Visual unavailable: descriptor budget]"
                else out="```arcsen-ui\n"..encoded.."\n```" end
            end
        else return nil,"STRUCTURED_MISMATCH" end
        if #out>0 then
            bytes+=#out+(#parts>0 and 1 or 0)
            if bytes>limit then return nil,"INVALID_RESPONSE" end
            table.insert(parts,out)
        end
    end
    local text=table.concat(parts,"\n")
    if not text:match("%S") then return nil,"STRUCTURED_MISMATCH" end
    return text
end
return S
