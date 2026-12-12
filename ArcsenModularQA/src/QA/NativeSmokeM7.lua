-- Compiled only. Native owner acceptance: explicit authorized PlayerGui host; no live external adapter configured.
return function(Arcsen,host)
    local app,why=Arcsen.mount(host,{settings={OpenExplorer=true,AllowCam=true}})
    assert(app,why)
    local ok,result=pcall(function()
        assert(app:open());assert(app:newChat())
        local id=assert(app.state.projects:save({version=1,type="ui",title="Native local fixture",
            descriptor='{"version":1,"nodes":[{"id":"text","kind":"text","text":"Saved project fixture"}]}'}))
        assert(app.state.projects:open(id))
        assert(not app.sandbox:effective("URL"));assert(not app.sandbox:effective("Download"))
        return "Local permission and project contracts mounted. Owner UAT: inspect Settings panels, open project, review owned Explorer and viewport, close/revoke; verify actual mobile layout and authorized adapters separately."
    end)
    app:destroy();assert(ok,result);return result
end
