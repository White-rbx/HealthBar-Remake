-- Explicit, fixture-only ExperienceSettings integration boundary.
-- A trusted LocalScript in its own experience supplies the instances;
-- no discovery, global hooks, privileged API, external adapter or credentials.
local esHosts,esButtons=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
local esToggleRoutes=setmetatable({}, {__mode="k"})
local esPaletteKeys={background=true,panel=true,text=true,user=true,assistant=true}
local function esPalette(value)
    if value==nil then return true,nil end
    if type(value)~="table" or getmetatable(value)~=nil then return false end
    local copy={}
    for k,c in pairs(value) do
        if not esPaletteKeys[k] or typeof(c)~="Color3" then return false end
        for _,n in ipairs({c.R,c.G,c.B}) do
            if type(n)~="number" or n~=n or n<0 or n>1 then return false end
        end
        copy[k]=c
    end
    return true,next(copy) and copy or nil
end
local function esScale(value)
    return type(value)=="number" and value==value and value>=.5 and value<=1.25
end
function Bundle.mountExperienceSettings(host,options)
    if type(options)~="table" or options.authorized~=true then return nil,"QA_OWNER_APPROVAL_REQUIRED" end
    for k in pairs(options) do
        if not table.find({"authorized","topBar","palette","uiScale","openOnMount","fixtureCharacters","originalSession","adoptRoot"},k) then return nil,"ES_UNSUPPORTED_OPTION" end
    end
    if options.openOnMount~=nil and type(options.openOnMount)~="boolean" then return nil,"ES_INVALID_OPEN_OPTION" end
    if options.adoptRoot~=nil and type(options.adoptRoot)~="boolean" then return nil,"QA_INVALID_ADOPT_OPTION" end
    if options.adoptRoot and options.originalSession~=true then return nil,"QA_ADOPT_ORIGINAL_ONLY" end
    if options.originalSession~=nil and type(options.originalSession)~="boolean" then return nil,"QA_INVALID_ORIGINAL_OPTION" end
    if options.fixtureCharacters~=nil and type(options.fixtureCharacters)~="boolean" then return nil,"ES_INVALID_CHARACTER_OPTION" end
    local valid,palette=esPalette(options.palette)
    if not valid then return nil,"ES_INVALID_PALETTE" end
    local scale=if options.uiScale==nil then 1 else options.uiScale
    if not esScale(scale) then return nil,"ES_INVALID_SCALE" end
    local reason=preflight(host,{authorized=true,mode="Fixture",originalSession=options.originalSession==true,adoptRoot=options.adoptRoot==true})
    if reason then return nil,reason end
    if esHosts[host] then return nil,"ES_ALREADY_MOUNTED" end
    local button=options.topBar
    local playerGui=game:GetService("Players").LocalPlayer:FindFirstChildOfClass("PlayerGui")
    if button~=nil then
        if typeof(button)~="Instance" or not button:IsA("GuiButton") or not button:IsDescendantOf(playerGui)
            or button==host or button:IsDescendantOf(host) or host:IsDescendantOf(button) or esButtons[button] or button:FindFirstChild("ArcsenUnreadBadge") or options.adoptRoot and button:FindFirstChild("Counter") then
            return nil,"ES_INVALID_TOPBAR"
        end
    end
    local screen=host:FindFirstAncestorOfClass("ScreenGui")
    local nativeMenu=options.adoptRoot and host.Parent or nil
    local nativeButtonParent=nativeMenu and button and button.Parent or nil
    if nativeMenu then
        local top=nativeMenu:FindFirstChild("TopBar")
        local holder=top and top:FindFirstChild("Holder")
        if not holder or not button or holder:FindFirstChild("z8_ChatGPT")~=button then return nil,"ES_NATIVE_TOPBAR_REQUIRED" end
    end
    local lease={}
    esHosts[host]=lease;if button then esButtons[button]=lease end
    local controller,why=Bundle.mount(host,{authorized=true,mode="Fixture",originalSession=options.originalSession==true,adoptRoot=options.adoptRoot==true})
    if not controller then
        esHosts[host]=nil;if button then esButtons[button]=nil end
        return nil,why
    end
    local app=controller.app
    local scope=resolve("src:Cleanup").new()
    local branding=resolve("src:Branding")
    local stopped=false
    local openAllowed=true
    local adapter={}
    local lastImage,originalImage
    local function finalize()
        if stopped then return end
        stopped=true;esToggleRoutes[adapter]=nil;scope:destroy()
        if esHosts[host]==lease then esHosts[host]=nil end
        if button and esButtons[button]==lease then esButtons[button]=nil end
    end
    function adapter:destroy()
        if stopped then return end
        finalize();controller:destroy()
    end
    adapter.endSession=adapter.destroy
    local function approved()
        if stopped or app.destroyed then return false end
        local ok,result=pcall(function()
            return host:IsDescendantOf(playerGui) and host:FindFirstAncestorOfClass("ScreenGui")==screen
                and screen:GetAttribute("PrivateQAApproved")==true and screen:GetAttribute("ProviderMode")~="Live"
                and (not nativeMenu or screen:GetAttribute("NativeArcsenHost")==true and host.Parent==nativeMenu and nativeMenu.Parent==screen)
                and (not button or button:IsDescendantOf(playerGui) and (not nativeButtonParent or button.Parent==nativeButtonParent and button:IsDescendantOf(nativeMenu)))
        end)
        if not ok or not result then adapter:destroy();return false end
        return true
    end
    function adapter:open()
        if not approved() then return false,"ES_SESSION_ENDED" end
        if not openAllowed then return false,"ES_OPEN_DISABLED" end
        return controller:open()
    end
    function adapter:close()
        if not approved() then return false,"ES_SESSION_ENDED" end
        return controller:hide()
    end
    function adapter:setOpenAllowed(value)
        if not approved() then return false,"ES_SESSION_ENDED" end
        if type(value)~="boolean" then return false,"ES_INVALID_OPEN_OPTION" end
        openAllowed=value
        if not value then return controller:hide() end
        return true
    end
    function adapter:isOpen() return approved() and app.opened or false end
    function adapter:capabilities()
        if not approved() then return {active=false} end
        return {active=true,providerMode="Fixture",topBar=button~=nil,theme=true,uiScale=true,
            clipboard=false,network=false,storage=false,media=false,sessionLifecycle=true}
    end
    function adapter:setTheme(value)
        if not approved() then return false,"ES_SESSION_ENDED" end
        local ok,new=esPalette(value)
        if not ok then return false,"ES_INVALID_PALETTE" end
        local old=app.options.palette
        local equal=(old==nil and new==nil) or old~=nil and new~=nil
        if equal and old then
            for key in pairs(esPaletteKeys) do
                local a,b=old[key],new[key]
                if (a==nil)~=(b==nil) or a and (a.R~=b.R or a.G~=b.G or a.B~=b.B) then equal=false;break end
            end
        end
        if equal then return true end
        app.options.palette=new
        if app.state.settings.Theme=="Host" then
            app.view:applyTheme();app.view:applyMessageSettings("Theme")
            app.view.previewKey=nil;app.view:updatePreview()
        end
        return true
    end
    function adapter:setScale(value)
        if not approved() then return false,"ES_SESSION_ENDED" end
        if not esScale(value) then return false,"ES_INVALID_SCALE" end
        if app.view.hostScale.Scale~=value then app.view.hostScale.Scale=value end
        return true
    end
    local function syncButton()
        if button and button:IsA("ImageButton") then
            local image=app.view.root.Visible and branding.openImage or branding.closedImage
            button.Image=image;lastImage=image
        end
        if nativeMenu and app.topBadge then app.topBadge.Visible=not app.view.root.Visible and app:getNotifications().total>0 end
    end
    -- Ensure cleanup also happens if the application root is destroyed directly.
    app.cleanup:add(finalize)
    local wired=pcall(function()
        scope:connect(host.Destroying,function() adapter:destroy() end)
        scope:connect(screen.Destroying,function() adapter:destroy() end)
        scope:connect(host.AncestryChanged,function() approved() end)
        scope:connect(screen.AncestryChanged,function() approved() end)
        scope:connect(screen:GetAttributeChangedSignal("PrivateQAApproved"),function() approved() end)
        scope:connect(screen:GetAttributeChangedSignal("ProviderMode"),function() approved() end)
        if nativeMenu then scope:connect(screen:GetAttributeChangedSignal("NativeArcsenHost"),function() approved() end) end
        if button then
            if button:IsA("ImageButton") then
                originalImage=button.Image
                scope:add(function() if button.Parent and button.Image==lastImage then button.Image=originalImage end end)
            end
            scope:connect(button.Destroying,function() adapter:destroy() end)
            scope:connect(button.AncestryChanged,function() approved() end)
            scope:connect(button.Activated,function()
                local route=esToggleRoutes[adapter]
                if route then route()
                elseif adapter:isOpen() then adapter:close() else adapter:open() end
            end)
            scope:connect(app.view.root:GetPropertyChangedSignal("Visible"),syncButton)
            local badge=app.view:label(nativeMenu and "Counter" or "ArcsenUnreadBadge",button,"",nativeMenu and UDim2.fromOffset(30,30) or UDim2.fromOffset(42,18),nativeMenu and UDim2.fromOffset(15,20) or UDim2.new(1,-42,0,0),nativeMenu and 10 or 12)
            scope:add(function() app.topBadge=nil;badge:Destroy() end)
            badge.BackgroundTransparency=0;badge.BackgroundColor3=nativeMenu and Color3.fromRGB(0,85,255) or Color3.fromRGB(190,45,65);badge.ZIndex=10;badge.Visible=false
            if nativeMenu then badge.BorderMode=Enum.BorderMode.Inset;badge.BorderSizePixel=5;badge.AutomaticSize=Enum.AutomaticSize.X end
            app.view:corner(badge,nativeMenu and 1 or 6);app.topBadge=badge
            app.view:refreshHistory()
        end
        assert(adapter:setTheme(palette));assert(adapter:setScale(scale))
        -- Standalone smoke fixture keeps its historical opt-in artwork. The integrated
        -- experience starts according to the original default-disabled preferences.
        if options.fixtureCharacters==false then
            assert(app:setSetting("MascotEnabled",false));assert(app:setSetting("PetEnabled",false))
        end
        if options.openOnMount==false then assert(adapter:close()) end
        syncButton()
    end)
    if not wired then adapter:destroy();return nil,"ES_HOST_WIRING_FAILED" end
    return table.freeze(adapter)
end
