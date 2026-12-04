do
    local api=loc.API
    api.ChatPreferences={NewAIResponse=true,MathRendering=true}
    api.ChatUIMode="Allow"
    local cases={
        {"Explain aleph-null","Standard"},
        {"Draw a sunset using shapes","Native","illustration"},
        {"Build a 3D model with orbit controls","Generative"},
        {"Show a titled content preview for this plan","Native","preview"},
        {"เขียนโค้ด HTML ใส่กล่องโค้ด","Standard"},
    }
    for _,case in ipairs(cases) do
        local route,expects,include,scene,native=api.GetResponseRoute("fresh",case[1])
        assert(route==case[2] and native==case[3])
        local prompt,sections=api.BuildSystemPrompt("fresh",case[1],route,include,scene,native)
        assert(prompt:find("Markdown Rendering: ON",1,true))
        if scene then
            assert(prompt:find('camera.mode "orbit" with interaction.AllowRotation',1,true) and not scene.motion)
        elseif native=="preview" then
            assert(prompt:find('"type":"code-block"',1,true))
            assert(sections.Native and not sections.Generative)
        end
        print("PRE4527_SYSTEM_BYTES",case[1],#prompt,sections.Core,sections.Native or 0,sections.Generative or 0)
    end
    print("PASS response prompt contracts for natural Thai/English preview, math, illustration and orbit")
    local issue=api.GenerationTrace.json('{"x":[1}}')
    local calls=0
    local candidate=api.UIRecovery.run({RecoveryLimit=1},"Invalid UI data",issue,function()
        calls+=1; return true,"synthetic"
    end,function() return true end,function() end,function(raw) return raw=="synthetic" and {spec=true} end)
    assert(candidate and calls==1)
    print("PASS a structured JSON issue remains eligible for explicitly enabled bounded recovery")
end
