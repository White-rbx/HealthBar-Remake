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

local build=loc.API.BuildImageQueryIntent
local relevance=loc.API.ImageTitleRelevance
check("UTF-8 query truncation remains valid at a 180-byte boundary",function()
    local policy=assert(build("Find a photo of X "..string.rep("ก",100)))
    assert(#policy.query<=180 and utf8.len(policy.query) and utf8.len(policy.subject))
    assert(policy.subject:find("X ",1,true)==1)
end)
check("query strips only framing and preserves case and proper names",function()
    local policy=assert(build("Please show me a photo of The Who from the internet"))
    assert(policy.subject=="The Who" and policy.query=="The Who photo")
    policy=assert(build("Find an image of Where The Wild Things Are"))
    assert(policy.subject=="Where The Wild Things Are")
end)
check("Thai request removes literal framing without inventing translation",function()
    local policy=assert(build("ขอรูปแมวจากอินเทอร์เน็ต"))
    assert(policy.subject=="แมว" and policy.query=="แมว")
    policy=assert(build("ช่วยส่งภาพดาวเสาร์มาให้หน่อย"))
    assert(policy.subject=="ดาวเสาร์")
end)
check("explicit real-photo requirement and exclusion are retained",function()
    local policy=assert(build("Find a real photo of Saturn, not an illustration"))
    assert(policy.subject=="Saturn" and policy.kind=="photo" and policy.excludeDrawings)
    assert(policy.query:find("not an illustration",1,true))
    assert(relevance(policy,"File:Saturn from Cassini.jpg")=="match")
    assert(relevance(policy,"File:Saturn illustration.png")=="mismatch")
end)
check("empty or contextual request does not invent a subject",function()
    for _,v in ipairs({"Find a photo","Find a photo of","Find another one","ขออีกรูป","ขอรูป",string.char(255)}) do
        assert(build(v)==nil,v)
    end
end)
check("existing sensitive-data redaction guard denies a query, not a weak rewrite",function()
    loc.API.Active.APIKey="synthetic-test-key"
    local query,reason=build("Find an image of synthetic-test-key")
    assert(query==nil and reason=="private-input")
    loc.API.Active.APIKey=nil
end)
check("metadata relevance requires all meaningful whole words",function()
    local policy=assert(build("Show me a photo of mountain sunset"))
    assert(relevance(policy,"File:Sunset over mountains.jpg")=="match")
    assert(relevance(policy,"File:City sunset.jpg")=="mismatch")
    assert(relevance({subject="cat"},"File:Catalog.jpg")=="mismatch")
end)
check("Thai or cross-language title uncertainty is distinguished from match",function()
    local policy=assert(build("ขอรูปแมว"))
    assert(relevance(policy,"File:แมวสีส้ม.jpg")=="match")
    assert(relevance(policy,"File:Orange cat.jpg")=="unknown")
end)
check("exact URL alone cannot ground an unrelated selected image",function()
    local good={title="File:Sunset over mountains.jpg",url="https://example.invalid/good.png"}
    local wrong={title="File:Car at sunset.jpg",url="https://example.invalid/wrong.png"}
    local m={{text="Keep this prose",imageSources={wrong.url,good.url}}}
    local policy=assert(build("Show me a photo of mountain sunset"))
    local selected,urls=filter(m,{wrong,good},policy)
    assert(#selected==1 and #urls==1 and urls[1]==good.url and m[1].text=="Keep this prose")
    local none={{text="Keep",imageSources={wrong.url}}}
    local found=filter(none,{wrong,good},policy)
    assert(#found==0 and #none[1].imageSources==0)
end)
check("English and Thai retrieval, artwork, correction, analysis and explanation are distinct",function()
    local cases={
        {"Show me a sunset photo","retrieval"},{"Find a real photo of Saturn","retrieval"},
        {"Find a cat image, not an illustration","retrieval"},{"ขอรูปแมว","retrieval"},
        {"ขอดูภาพดาวเสาร์","retrieval"},{"ส่งภาพดาวเสาร์มาให้หน่อย","retrieval"},
        {"หาภาพพระอาทิตย์ตกจากอินเทอร์เน็ต","retrieval"},{"Draw a sunset using shapes","illustration"},
        {"วาดรูปแมวด้วย Native UI","illustration"},{"Show a picture using Native UI","illustration"},
        {"Explain how image search works","explanation"},{"Analyze the attached image","analysis"},
        {"Wrong image","correction"},{"ขออีกรูป","correction"},{"รูปนี้ไม่ตรง","correction"},
        {"Find a photo of a cat, text only","none"},{"Create a bar chart","none"},
    }
    for _,v in ipairs(cases) do assert(loc.API.ClassifyImageIntent(v[1])==v[2],v[1]) end
end)
check("correction uses only related earlier current-chat subject",function()
    local chat={Messages={{role="user",text="ขอรูปแมว"},{role="assistant",text="Unavailable"},{role="user",text="ขออีกรูป"}}}
    local intent,policy=loc.API.ResolveImageRequest(chat,3,chat.Messages[3].text)
    assert(intent=="correction" and policy.subject=="แมว")
    table.insert(chat.Messages,{role="assistant",text="Unavailable"})
    table.insert(chat.Messages,{role="user",text="wrong image"})
    intent,policy=loc.API.ResolveImageRequest(chat,5,"wrong image")
    assert(policy and policy.subject=="แมว")
end)
check("unrelated later turns and independent chats do not inherit old image topic",function()
    local chat={Messages={{role="user",text="Find a photo of a cat"},{role="assistant",text="Unavailable"},
        {role="user",text="Tell me about math"},{role="assistant",text="math"},{role="user",text="Wrong image"}}}
    local intent,policy=loc.API.ResolveImageRequest(chat,5,"Wrong image")
    assert(intent=="correction" and not policy)
    intent,policy=loc.API.ResolveImageRequest({Messages={{role="user",text="Wrong image"}}},1,"Wrong image")
    assert(intent=="correction" and not policy)
end)
