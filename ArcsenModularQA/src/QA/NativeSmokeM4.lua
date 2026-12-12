-- Optional native smoke for an authorized host with a local deterministic provider fixture.
-- Compiled in CLI; not executed without actual Roblox host.
local Fixture=if script then require(script.Parent.FixtureProvider) else require("./FixtureProvider")
return function(Arcsen,host)
    local fixture=Fixture.new()
    local app,reason=Arcsen.mount(host,{provider=fixture.config})
    assert(app,reason)
    local ok,result=pcall(function()
        assert(app:open()); assert(app:updateDraft("First local fixture question"))
        local id=app.state.activeId; assert(app:submit())
        assert(app:newChat()); fixture:success(1,"Synthetic background reply")
        assert(app:getNotifications().byChat[id]==1)
        assert(app:renameChat(id,"Reviewed history")); assert(app:pinChat(id,true)); assert(app:selectChat(id))
        assert(app:getNotifications().byChat[id]==0)
        assert(app:setSetting("Theme","Light")); assert(app:setSetting("ChatBackgroundTransparency",.35))
        assert(app.view.current.BackgroundTransparency==.35)
        local bundle=assert(app:exportState()); assert(bundle.version==3)
        local plan=assert(app:previewRemoval(id,"delete")); assert(app:cancelRemoval()); assert(app.state.chats[id])
        return "Native smoke assertions finished; visual, touch, storage durability and live provider acceptance remain separate."
    end)
    app:destroy()
    assert(not host:FindFirstChild("Arcsen"))
    assert(ok,result); return result
end
