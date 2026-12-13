-- Connected original-first initializer. The host supplies its owned empty
-- native Frame; the original constructor creates and owns the application.
-- This is a static ModuleScript/LocalScript interface, not a remote loader.
function Bundle.initializeOriginal(host,options)
    if type(options)~="table" or options.authorized~=true then return nil,"QA_OWNER_APPROVAL_REQUIRED" end
    for k in pairs(options) do
        if not table.find({"authorized","topBar","palette","uiScale","openOnMount","qaParent","qaTopBar","sourceCommit","adoptRoot"},k) then
            return nil,"QA_UNSUPPORTED_ORIGINAL_OPTION"
        end
    end
    if options.adoptRoot~=nil and type(options.adoptRoot)~="boolean" then return nil,"QA_INVALID_ADOPT_OPTION" end
    if options.qaParent==nil and (options.qaTopBar~=nil or options.sourceCommit~=nil) then return nil,"QA_INTEGRATION_HOST_REQUIRED" end
    local original,why=Bundle.mountExperienceSettings(host,{
        authorized=true,topBar=options.topBar,palette=options.palette,uiScale=options.uiScale,
        openOnMount=options.openOnMount,originalSession=true,fixtureCharacters=false,adoptRoot=options.adoptRoot==true
    })
    if not original then return nil,why end
    local integration
    if options.qaParent~=nil then
        local success,category,code=pcall(function()
            local root=assert(options.adoptRoot and host or host:FindFirstChild("Arcsen"))
            local settings=root:FindFirstChild("Window"):FindFirstChild("InsideWindow"):FindFirstChild("SettingsPage"):FindFirstChild("Settings")
            return Bundle.mountIntegratedQA(root,{authorized=true,settingsParent=settings,qaParent=options.qaParent,
                qaTopBar=options.qaTopBar,palette=options.palette,uiScale=options.uiScale,sourceCommit=options.sourceCommit})
        end)
        if not success or not category then original:destroy();return nil,success and code or "QA_ORIGINAL_INTEGRATION_FAILED" end
        integration=category
    end
    local api={}
    function api:open()
        if integration and integration:diagnostics().initialized then integration:returnToOriginal() end
        return original:open()
    end
    function api:close()
        if integration and integration:diagnostics().initialized then integration:close() end
        return original:close()
    end
    function api:setTheme(palette)
        local ok,code=original:setTheme(palette)
        if ok and integration then return integration:setTheme(palette) end
        return ok,code
    end
    function api:setScale(value)
        local ok,code=original:setScale(value)
        if ok and integration then return integration:setScale(value) end
        return ok,code
    end
    function api:capabilities()
        local cap=original:capabilities()
        cap.originalFirst=true;cap.integratedQA=integration~=nil
        return cap
    end
    function api:qaDiagnostics() return integration and integration:diagnostics() or {authorized=false,initialized=false} end
    function api:destroy()
        if integration then integration:destroy();integration=nil end
        original:destroy()
    end
    api.endSession=api.destroy
    if integration and options.topBar then
        esToggleRoutes[original]=function()
            -- Original TopBar returns from the separate QA surface instead of
            -- toggling a hidden original session behind that surface.
            local qaRoot=options.qaParent:FindFirstChild("Arcsen")
            if qaRoot and qaRoot.Visible then api:open()
            elseif original:isOpen() then api:close()
            else api:open() end
        end
    end
    return table.freeze(api)
end
