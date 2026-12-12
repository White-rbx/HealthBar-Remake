-- Native-client M2 smoke test, NOT executed by the CLI suite.
-- Invoke only in a permitted test host; provider is an explicit local fixture.
local Fixture=if script then require(script.Parent.FixtureProvider) else require("./FixtureProvider")
return function(Arcsen,host)
    local fixture=Fixture.new()
    local app,reason=Arcsen.mount(host,{provider=fixture.config,settings={UserNickname="Native QA"}})
    assert(app,reason)
    local ok,result=pcall(function()
        assert(app:open())
        assert(app:updateDraft("ภาษาไทย native smoke"))
        local id=app.state.activeId
        assert(app:formatDraft("Bold",1,#"ภาษาไทย"+1))
        assert(app:submit()); assert(app:getRequestStatus(id).state=="generating")
        assert(app:updateDraft("Keep this draft"))
        fixture:success(1,"Synthetic native smoke response")
        assert(app:getRequestStatus(id).state=="completed")
        assert(app.state.chats[id].messages[2].fixture)
        assert(app.view.box.Text=="Keep this draft")
        assert(app:submit()); assert(app:cancelRequest(id))
        fixture:success(2,"Late test response must be ignored")
        assert(app:getRequestStatus(id).state=="cancelled")
        assert(app:retry(id)); fixture:success(3,"Synthetic retry")
        assert(app:getRequestStatus(id).state=="completed")
        return "Native M2 fixture assertions completed. Live provider and visual UAT remain separate."
    end)
    app:destroy()
    assert(not host:FindFirstChild("Arcsen"))
    assert(ok,result)
    return result
end
