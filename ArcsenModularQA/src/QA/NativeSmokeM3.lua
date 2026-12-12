-- Authorized native-client smoke procedure; NOT executed by the CLI suite.
local Fixture=if script then require(script.Parent.FixtureProvider) else require("./FixtureProvider")
local D=if script then require(script.Parent.Descriptors) else require("./Descriptors")
local function find(root,name)
    for _,o in ipairs(root:GetDescendants()) do if o.Name==name then return o end end
end
return function(Arcsen,host)
    local fixture=Fixture.new()
    local app,reason=Arcsen.mount(host,{provider=fixture.config,settings={NoLazyRender=true}})
    assert(app,reason)
    local ok,result=pcall(function()
        assert(app:open()); assert(app:updateDraft("Thai ไทย $x^2$ [[icon:heart]]")); assert(app:submit())
        fixture:success(1,"Deterministic native smoke\n"..D.fence(D.controls).."\n"..D.fence(D.cheap).."\n"..D.fence(D.scene))
        task.wait()
        assert(find(app.view.current,"DeclarativeUI"))
        assert(find(app.view.current,"LayoutCanvas"))
        assert(not find(app.view.current,"Viewport"))
        assert(find(app.view.current,"InlineIcon_heart"))
        assert(app:close()); assert(app.view.renderer.live==0)
        assert(app:open()); task.wait()
        assert(find(app.view.current,"DeclarativeUI"))
        return "Native smoke assertions completed. Touch, visual, asset and Android UAT remain separate."
    end)
    app:destroy()
    assert(not host:FindFirstChild("Arcsen"))
    assert(ok,result); return result
end
