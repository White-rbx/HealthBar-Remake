local E = dofile((arg and arg[1]) or "pre7-1-test/NativeWebEvidence.lua")
local n=0
local function eq(actual, expected, label)
    n=n+1
    assert(actual==expected, (label or "assertion "..n)..": "..tostring(actual).." ~= "..tostring(expected))
end
local function gem(metadata, context)
    return { candidates = {{ groundingMetadata=metadata, urlContextMetadata=context }} }
end
local x=E.inspect("gemini",gem({
    groundingChunks={
        {web={uri="https://example.test/news?private=secret",title="RAW_TITLE"}},
        {web={uri="https://example.test/news?private=secret"}},
        {web={uri="https://EXAMPLE.test/other"}},
        {web={uri="https://another.test/page#secret"}},
        {web={uri="javascript:alert(1)"}},
        {web={uri="https://user:password@example.test/"}},
        {retrievedContext={uri="https://unknown.test"}},
    },
    webSearchQueries={"PRIVATE_QUERY","",false,"  ","test"},
    searchEntryPoint={renderedContent="<script>RAW_HTML</script>"}
},{
    urlMetadata={
        {urlRetrievalStatus="URL_RETRIEVAL_STATUS_SUCCESS",retrievedUrl="https://example.test/private"},
        {urlRetrievalStatus="URL_RETRIEVAL_STATUS_ERROR"},
        {urlRetrievalStatus="URL_RETRIEVAL_STATUS_UNSAFE"},
        {urlRetrievalStatus="NEW_STATUS"},
    }
}))
eq(x.provider,"gemini")
eq(x.state,"sources_present")
eq(x.citationCount,4)
eq(x.invalidCitationCount,2)
eq(x.uniqueSourceCount,3)
eq(#x.hosts,2)
eq(x.hosts[1],"example.test")
eq(x.hosts[2],"another.test")
eq(x.queryCount,2)
eq(x.suggestionMarkupPresent,true)
eq(x.urlContext.retrieved,1)
eq(x.urlContext.failed,2)
eq(x.urlContext.unknown,1)
eq(x.diagnosticOnly,true)
eq(x.truncated,false)
local function contains(v,needle)
    if type(v)=="string" then return v:find(needle,1,true)~=nil end
    if type(v)=="table" then
        for k,item in pairs(v) do
            if contains(k,needle) or contains(item,needle) then return true end
        end
    end
    return false
end
for _,needle in ipairs({"secret","RAW_TITLE","RAW_HTML","PRIVATE_QUERY","https://","password","NEW_STATUS"}) do
    eq(contains(x,needle),false,"redact "..needle)
end
eq(E.inspect("gemini",gem({webSearchQueries={"one"}})).state,"search_metadata_without_sources")
eq(E.inspect("gemini",gem({searchEntryPoint={renderedContent="markup"}})).state,"search_metadata_without_sources")
eq(E.inspect("gemini",gem(nil,{urlMetadata={{urlRetrievalStatus="URL_RETRIEVAL_STATUS_ERROR"}}})).state,"url_context_only")
eq(E.inspect("gemini",gem({groundingChunks={{web={uri="http://example.test"}}}})).state,"invalid_sources")
eq(E.inspect("gemini",{}).state,"no_evidence")
eq(E.inspect("gemini",false).state,"no_evidence")
eq(E.inspect("gemini",{candidates="bad"}).state,"no_evidence")
eq(E.inspect("deepseek",{}).state,"unsupported_provider")
eq(E.inspect(nil,{}).provider,"unsupported")
local response=E.inspect("openai",{output={
    {type="web_search_call",status="completed",action={query="PRIVATE_QUERY"}},
    {type="web_search_call",status="failed"},
    {type="message",role="user",content={{type="output_text",annotations={{type="url_citation",url="https://user.test/"}}}}},
    {type="message",role="assistant",content={
        {type="output_text",text="RAW_TEXT",annotations={
            {type="url_citation",url="https://example.test/a",title="RAW_TITLE"},
            {type="url_citation",url="https://example.test/a"},
            {type="other",url="https://other.test"},
        }},
        {type="refusal",annotations={{type="url_citation",url="https://wrong.test"}}}
    }}
}})
eq(response.state,"sources_present")
eq(response.completedSearchCalls,1)
eq(response.citationCount,2)
eq(response.uniqueSourceCount,1)
eq(#response.hosts,1)
eq(response.hosts[1],"example.test")
eq(contains(response,"PRIVATE_QUERY"),false)
eq(contains(response,"RAW_TEXT"),false)
eq(contains(response,"RAW_TITLE"),false)
eq(E.inspect("openai",{output={{type="web_search_call",status="completed"}}}).state,"search_metadata_without_sources")
eq(E.inspect("openai",{choices={{message={role="assistant",annotations={{type="url_citation",url_citation={url="https://docs.test/"}}}}}}}).hosts[1],"docs.test")
eq(E.inspect("openai",{choices={{message={role="user",annotations={{type="url_citation",url_citation={url="https://docs.test/"}}}}}}}).state,"no_evidence")
local malformed = {"https://a..b/","https://-abc.test","https://abc-.test","https://abc.test:443","https://abc.test space","https://abc.test\\evil.test","https://abc.test/%0A", "https://localhost/","https://"..string.rep("a",70)..".test","https://abc.test/"..string.rep("x",3000)}
for i,u in ipairs(malformed) do
    local r=E.inspect("gemini",gem({groundingChunks={{web={uri=u}}}}))
    -- Percent text within discarded paths does not alter the hostname.
    eq(r.citationCount,i==7 and 1 or 0,"hostname "..i)
end
local chunks={}
for i=1,100 do chunks[i]={web={uri="https://example.test/"..i}} end
local capped=E.inspect("gemini",gem({groundingChunks=chunks}))
eq(capped.citationCount,64)
eq(capped.uniqueSourceCount,64)
eq(capped.truncated,true)
for _,mode in ipairs({"Off","Auto","Search","Invalid"}) do
    local s=E.modeState(mode)
    eq(s.requested,mode=="Invalid" and "Off" or mode)
    eq(s.selected,"Off")
    eq(s.options[1].enabled,true)
    eq(s.options[2].enabled,false)
    eq(s.options[3].enabled,false)
    eq(s.liveSearchAvailable,false)
    eq(s.urlContextAvailable,false)
    eq(s.status,(mode=="Auto" or mode=="Search") and "native_search_unavailable" or "off")
end
local hostile={output={}}
local annotations={}
for i=1,64 do annotations[i]={type="url_citation",url="https://example.test/"..i} end
local parts={}
for i=1,64 do parts[i]={type="output_text",annotations=annotations} end
for i=1,64 do hostile.output[i]={type="message",role="assistant",content=parts} end
local heavy=E.inspect("openai",hostile)
eq(heavy.truncated,true)
eq(heavy.citationCount,64)
eq(heavy._scanRemaining,nil)
-- No provider metadata survives into the next inspection.
eq(E.inspect("gemini",{}).citationCount,0)
eq(#E.inspect("gemini",{}).hosts,0)
print("Pre.7.1 offline source assertions: "..n.."/"..n.." PASS")
