local filter=loc.API.FilterRetrievedImageSources
local first={title="Unrelated first result",url="https://example.invalid/first.png"}
local second={title="Selected result",url="https://example.invalid/second.png",source="https://example.invalid/source"}
local function check(name,fn)
    fn(); print("PASS "..name)
end
check("omitted marker never promotes first result",function()
    local m={{text="No relevant photo",imageSources={}}}
    local selected,urls=filter(m,{first,second})
    assert(#selected==0 and #urls==0 and #m[1].imageSources==0 and m[1].text=="No relevant photo")
end)
check("exact selected candidate retained with source metadata",function()
    local m={{text="Before",imageSources={second.url}},{text="After",imageSources={}}}
    local selected,urls=filter(m,{first,second})
    assert(#selected==1 and selected[1].result==second and selected[1].message==m[1])
    assert(#urls==1 and urls[1]==second.url and m[1].text=="Before" and m[2].text=="After")
end)
check("invented source page and changed URL rejected",function()
    local m={{text="Keep",imageSources={second.source,second.url.."?modified=1","https://example.invalid/invented.png"}}}
    local selected,urls=filter(m,{first,second})
    assert(#selected==0 and #urls==0 and #m[1].imageSources==0 and m[1].text=="Keep")
end)
check("duplicate marker across multiple messages retained only once",function()
    local m={{imageSources={second.url,second.url}},{imageSources={first.url,second.url}}}
    local selected,urls=filter(m,{first,second})
    assert(#selected==2 and urls[1]==second.url and urls[2]==first.url)
    assert(#m[1].imageSources==1 and #m[2].imageSources==1 and m[2].imageSources[1]==first.url)
end)
check("empty retrieved result list rejects all image markers",function()
    local m={{imageSources={first.url},text="Ordinary prose"}}
    local selected,urls=filter(m,{})
    assert(#selected==0 and #urls==0 and #m[1].imageSources==0 and m[1].text=="Ordinary prose")
end)
check("malformed candidate and non-HTTPS location ignored",function()
    local bad={url="http://example.invalid/bad.png"}
    local m={{imageSources={bad.url,42,second.url}}}
    local selected,urls=filter(m,{bad,false,second})
    assert(#selected==1 and #urls==1 and urls[1]==second.url)
end)
check("candidate budget limits selection to five returned entries",function()
    local candidates={}
    for i=1,6 do candidates[i]={url="https://example.invalid/"..i..".png"} end
    local m={{imageSources={candidates[6].url,candidates[5].url}}}
    local selected,urls=filter(m,candidates)
    assert(#selected==1 and urls[1]==candidates[5].url)
end)

check("explicit illustration and negative retrieval cannot trigger external search",function()
    for _,request in ipairs({
        "Show me an illustration of a mountain using shapes",
        "Show me a sunset picture with shapes",
        "Show me a photo, do not search",
        "Show a picture not from the internet",
        "Draw and show an illustration",
        "How to find an image",
        "ช่วยส่งรูปภาพ วาดภาพภูเขา ไม่ใช้ภาพจากอินเทอร์เน็ต",
        "ค้นหารูปภาพ แต่ไม่ต้องค้นหารูป"
    }) do assert(loc.API.ShouldSearchImages(request)==false,request) end
end)
check("existing retrieval detection remains unchanged for ordinary explicit requests",function()
    assert(loc.API.ShouldSearchImages("Find a photo of a cat"))
    assert(loc.API.ShouldSearchImages("ช่วยส่งรูปภาพแมว"))
    assert(not loc.API.ShouldSearchImages("Explain photosynthesis"))
end)
