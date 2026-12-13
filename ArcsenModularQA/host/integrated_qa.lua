-- Native, fixture-only QA category for an explicitly supplied original host.
-- The server-owned Player attribute is a presentation gate, NOT a backend secret
-- or privilege. No remote execution, production data, or external provider route.
local qaMounted,qaParents=setmetatable({}, {__mode="k"}),setmetatable({}, {__mode="k"})
local qaAuthAttribute="ArcsenPrivateQAAuthorized"
local qaVersion="Clean QA • M9 / Integrated QA"
function Bundle.mountIntegratedQA(originalRoot,options)
    if type(options)~="table" or options.authorized~=true then return nil,"QA_OWNER_APPROVAL_REQUIRED" end
    for k in pairs(options) do
        if not table.find({"authorized","settingsParent","qaParent","qaTopBar","palette","uiScale","sourceCommit"},k) then
            return nil,"QA_UNSUPPORTED_INTEGRATION_OPTION"
        end
    end
    if game==nil then return nil,"QA_NATIVE_HOST_UNAVAILABLE" end
    local ok,palette=esPalette(options.palette)
    if not ok then return nil,"ES_INVALID_PALETTE" end
    local scale=if options.uiScale==nil then 1 else options.uiScale
    if not esScale(scale) then return nil,"ES_INVALID_SCALE" end
    local pin=options.sourceCommit
    if pin~=nil and (type(pin)~="string" or #pin~=40 or not pin:match("^%x+$")) then return nil,"QA_INVALID_SOURCE_PIN" end
    local player=game:GetService("Players").LocalPlayer
    local pg=player and player:FindFirstChildOfClass("PlayerGui")
    local settings,host,button=options.settingsParent,options.qaParent,options.qaTopBar
    local function gui(v) return typeof(v)=="Instance" and v:IsA("GuiObject") and pg and v:IsDescendantOf(pg) end
    if not pg or type(player.UserId)~="number" or player.UserId<1 or player.UserId%1~=0 then return nil,"QA_LOCAL_PLAYER_REQUIRED" end
    if not gui(originalRoot) or not gui(settings) or not settings:IsDescendantOf(originalRoot)
        or not gui(host) or host==originalRoot or host:IsDescendantOf(originalRoot) or originalRoot:IsDescendantOf(host) then
        return nil,"QA_INTEGRATION_OWNERSHIP_REQUIRED"
    end
    if button and (not gui(button) or not button:IsA("GuiButton") or button:IsDescendantOf(originalRoot)
        or originalRoot:IsDescendantOf(button) or button==originalRoot or button==host
        or button:IsDescendantOf(host) or host:IsDescendantOf(button)) then return nil,"ES_INVALID_TOPBAR" end
    if qaMounted[originalRoot] or qaParents[host] or settings:FindFirstChild("ArcsenQACategory") then return nil,"QA_INTEGRATION_ALREADY_MOUNTED" end
    local screen=host:FindFirstAncestorOfClass("ScreenGui")
    if not screen then return nil,"QA_SCREEN_APPROVAL_REQUIRED" end
    local reason=preflight(host,{authorized=true,mode="Fixture"})
    if reason then return nil,reason end
    local scope=resolve("src:Cleanup").new()
    local sessionScope,controller,qaRoot=nil,nil,nil
    local enabled,stopped,confirmReset,swapped=false,false,false,false
    local previousVisible,diagnostic=true,"QA_NOT_INITIALIZED"
    local category,body,header,status,enableButton,resetButton,openButton,closeButton,returnButton
    local api={}
    qaMounted[originalRoot]=api;qaParents[host]=api
    local function authorized()
        -- Do not accept a caller-supplied username, UserId or authorization claim.
        return not stopped and player==game:GetService("Players").LocalPlayer
            and player:GetAttribute(qaAuthAttribute)==true
            and originalRoot:IsDescendantOf(pg) and settings:IsDescendantOf(originalRoot)
            and host:IsDescendantOf(pg) and host:FindFirstAncestorOfClass("ScreenGui")==screen
            and screen:GetAttribute("PrivateQAApproved")==true and screen:GetAttribute("ProviderMode")~="Live"
    end
    local function make(kind,name,parent,props)
        local o=Instance.new(kind);o.Name=name
        local ok=pcall(function() for k,v in pairs(props or {}) do o[k]=v end;o.Parent=parent end)
        if not ok then o:Destroy();error("QA_UI_CREATE_FAILED") end
        return o
    end
    local U,E,C=UDim2,Enum,Color3
    local function restore()
        if swapped then
            swapped=false
            if originalRoot.Parent then originalRoot.Visible=previousVisible end
        end
    end
    local function ready()
        return controller~=nil and controller:capabilities().active
    end
    local function refresh()
        if stopped or not category then return end
        local permitted=authorized()
        category.Visible=permitted
        local active=ready()
        local caps=active and controller:capabilities() or nil
        status.Text="Authorization: "..(permitted and "Authorized tester" or "Denied / unknown")
            .."\nVersion: "..qaVersion
            .."\nGitHub commit: "..(pin or "Not supplied by host")
            .."\nModules: 65 application + 11 QA"
            .."\nProvider: Local Fixture (no live requests)"
            .."\nHost: native • theme / UIScale • TopBar "..(button and "configured" or "not configured")
            .."\nExternal: clipboard / storage / network / media unavailable"
            .."\nInitialization: "..(active and "Ready" or "Not initialized")
            .."\nLast diagnostic: "..diagnostic
        enableButton.Text=enabled and "Disable QA Mode" or "Enable QA Mode"
        resetButton.Text=confirmReset and "Confirm reset (QA only)" or "Reset QA Session"
        openButton.Active=permitted and enabled;closeButton.Active=permitted and active
        returnButton.Active=permitted and active;resetButton.Active=permitted and active
    end
    local function disposeSession()
        -- Disconnect close/return signals before tearing down owned QA UI.
        local prior=controller;controller=nil;qaRoot=nil
        if sessionScope then sessionScope:destroy();sessionScope=nil end
        restore();confirmReset=false
        if prior then prior:destroy() end
    end
    local function revoke()
        enabled=false;diagnostic="QA_AUTHORIZATION_REQUIRED";disposeSession()
        if category then body.Visible=false;header.Text="▶ QA" end
    end
    local function check()
        if authorized() then return true end
        revoke();refresh();return false
    end
    local function syncVisibility()
        if stopped or not qaRoot then return end
        if not authorized() then revoke();refresh();return end
        if qaRoot.Visible then
            if not enabled then controller:close();return end
            if not swapped then previousVisible=originalRoot.Visible;swapped=true;originalRoot.Visible=false end
        else restore() end
        refresh()
    end
    local function newButton(parent,name,label,order)
        local b=make("TextButton",name,parent,{Size=U.new(1,-8,0,36),LayoutOrder=order,
            Font=E.Font.SourceSansSemibold,TextSize=16,TextWrapped=true,RichText=false,
            BackgroundTransparency=.3,BackgroundColor3=C.fromRGB(64,64,64),TextColor3=C.fromRGB(255,255,255),
            BorderSizePixel=2,BorderMode=E.BorderMode.Inset})
        make("UICorner","UICorner",b,{CornerRadius=UDim.new(0,5)})
        return b
    end
    local function connectAction(owner,button,fn)
        owner:connect(button.Activated,function()
            if button.Active~=false then fn() end
        end)
    end
    function api:enable(value)
        if not check() then return false,diagnostic end
        if type(value)~="boolean" then return false,"QA_INVALID_MODE" end
        enabled=value;confirmReset=false
        if ready() then controller:setOpenAllowed(enabled) end
        if not enabled then restore() end
        diagnostic=enabled and "QA_MODE_ENABLED" or "QA_MODE_DISABLED";refresh();return true
    end
    function api:open()
        if not check() then return false,diagnostic end
        if not enabled then diagnostic="QA_MODE_DISABLED";refresh();return false,diagnostic end
        if ready() then
            local good,code=controller:open()
            diagnostic=good and "QA_READY" or (code or "QA_OPEN_FAILED");syncVisibility();refresh();return good,code
        end
        disposeSession()
        local c,why=Bundle.mountExperienceSettings(host,{authorized=true,topBar=button,palette=palette,uiScale=scale,
            openOnMount=false,fixtureCharacters=false})
        if not c then diagnostic=why or "QA_START_FAILED";refresh();return false,diagnostic end
        controller=c;qaRoot=host:FindFirstChild("Arcsen")
        sessionScope=resolve("src:Cleanup").new()
        local wired=pcall(function()
            assert(qaRoot)
            sessionScope:connect(qaRoot:GetPropertyChangedSignal("Visible"),syncVisibility)
            sessionScope:connect(qaRoot.Destroying,function()
                restore();diagnostic="QA_SESSION_ENDED";confirmReset=false
                -- Release the integration's own handlers; Arcsen's own Destroying
                -- connection handles the session itself.
                local oldScope=sessionScope;sessionScope=nil;controller=nil;qaRoot=nil
                if oldScope then oldScope:destroy() end
                refresh()
            end)
            local qaSettings=qaRoot:FindFirstChild("Window"):FindFirstChild("InsideWindow"):FindFirstChild("SettingsPage"):FindFirstChild("Settings")
            local b=newButton(qaSettings,"ReturnToOriginalArcsen","Return to Original Arcsen",-1)
            sessionScope:add(function() b:Destroy() end)
            connectAction(sessionScope,b,function() api:close() end)
        end)
        if not wired then disposeSession();diagnostic="QA_INTEGRATION_WIRING_FAILED";refresh();return false,diagnostic end
        local good,code=c:open()
        if not good then disposeSession();diagnostic=code or "QA_OPEN_FAILED";refresh();return false,diagnostic end
        diagnostic="QA_READY";syncVisibility();refresh();return true
    end
    function api:close()
        if not check() then return false,diagnostic end
        confirmReset=false
        if ready() then controller:close() end
        restore();diagnostic="QA_HIDDEN";refresh();return true
    end
    api.returnToOriginal=api.close
    function api:requestReset()
        if not check() or not ready() then return false,"QA_SESSION_REQUIRED" end
        confirmReset=true;diagnostic="QA_RESET_CONFIRMATION_REQUIRED";refresh();return true
    end
    function api:cancelReset()
        if not check() then return false,diagnostic end
        confirmReset=false;diagnostic="QA_RESET_CANCELLED";refresh();return true
    end
    function api:confirmReset()
        if not check() then return false,diagnostic end
        if not confirmReset or not ready() then return false,"QA_RESET_CONFIRMATION_REQUIRED" end
        disposeSession();diagnostic="QA_SESSION_RESET";refresh()
        -- Keep QA mode enabled, but require an explicit new Open.
        return true
    end
    function api:setTheme(value)
        if stopped then return false,"QA_STOPPED" end
        local valid,new=esPalette(value)
        if not valid then return false,"ES_INVALID_PALETTE" end
        palette=new
        if ready() then controller:setTheme(palette) end
        local panel=palette and palette.panel or C.fromRGB(50,50,50)
        local textColor=palette and palette.text or C.fromRGB(255,255,255)
        local function luminance(c)
            local r,g,b=c.R,c.G,c.B
            if math.max(r,g,b)>1 then r/=255;g/=255;b/=255 end
            local function linear(a) return a<=.04045 and a/12.92 or ((a+.055)/1.055)^2.4 end
            return .2126*linear(r)+.7152*linear(g)+.0722*linear(b)
        end
        local a,b=luminance(textColor),luminance(panel)
        if (math.max(a,b)+.05)/(math.min(a,b)+.05)<4.5 then textColor=b>.179 and C.fromRGB(0,0,0) or C.fromRGB(255,255,255) end
        header.BackgroundColor3=panel;header.TextColor3=textColor
        for _,o in ipairs(body:GetChildren()) do
            if o:IsA("TextButton") or o:IsA("TextLabel") then o.TextColor3=textColor;if o:IsA("TextButton") then o.BackgroundColor3=panel end end
        end
        return true
    end
    function api:setScale(value)
        if stopped then return false,"QA_STOPPED" end
        if not esScale(value) then return false,"ES_INVALID_SCALE" end
        scale=value
        if ready() then return controller:setScale(value) end
        return true
    end
    function api:diagnostics()
        return {authorized=authorized(),enabled=enabled,initialized=ready(),provider="Fixture",version=qaVersion,sourceCommit=pin,
            moduleCount=76,lastDiagnostic=diagnostic,live=false}
    end
    function api:destroy()
        if stopped then return end
        stopped=true;enabled=false;disposeSession()
        qaMounted[originalRoot]=nil;qaParents[host]=nil
        scope:destroy()
        if category then category:Destroy();category=nil end
    end
    api.endSession=api.destroy
    local built=pcall(function()
        category=make("Frame","ArcsenQACategory",settings,{Size=U.new(1,-8,0,0),AutomaticSize=E.AutomaticSize.Y,
            LayoutOrder=9000,Visible=false,BackgroundColor3=C.fromRGB(0,255,255),BackgroundTransparency=.75,
            BorderMode=E.BorderMode.Inset,BorderSizePixel=5})
        make("UICorner","UICorner",category,{CornerRadius=UDim.new(0,5)})
        make("UIStroke","CategoryStroke",category,{Color=C.fromRGB(0,255,255),Thickness=1,ApplyStrokeMode=E.ApplyStrokeMode.Border})
        make("UIListLayout","Layout",category,{SortOrder=E.SortOrder.LayoutOrder,Padding=UDim.new(0,5),HorizontalAlignment=E.HorizontalAlignment.Center})
        header=newButton(category,"QAHeader","▶ QA",0);header.Size=U.new(1,-8,0,30)
        make("ImageLabel","CategoryIcon",header,{Image="rbxassetid://75649814233484",ImageColor3=C.fromRGB(0,255,255),
            Size=U.fromOffset(16,16),Position=U.new(0,5,.5,-8),BackgroundTransparency=1,ScaleType=E.ScaleType.Fit})
        make("UIPadding","CategoryPadding",header,{PaddingLeft=UDim.new(0,24),PaddingRight=UDim.new(0,4)})
        body=make("Frame","QABody",category,{Size=U.new(1,-8,0,0),LayoutOrder=1,AutomaticSize=E.AutomaticSize.Y,
            BackgroundTransparency=1,Visible=false})
        make("UIListLayout","Layout",body,{SortOrder=E.SortOrder.LayoutOrder,Padding=UDim.new(0,5),HorizontalAlignment=E.HorizontalAlignment.Center})
        status=make("TextLabel","QADiagnostics",body,{Size=U.new(1,-8,0,0),AutomaticSize=E.AutomaticSize.Y,LayoutOrder=0,
            Text="",TextWrapped=true,RichText=false,BackgroundTransparency=1,Font=E.Font.SourceSans,TextSize=14,
            TextColor3=C.fromRGB(255,255,255),TextXAlignment=E.TextXAlignment.Left})
        enableButton=newButton(body,"EnableQA","Enable QA Mode",1)
        openButton=newButton(body,"OpenQA","Open Arcsen QA",2)
        closeButton=newButton(body,"CloseQA","Close Arcsen QA",3)
        returnButton=newButton(body,"ReturnOriginal","Return to Original Arcsen",4)
        resetButton=newButton(body,"ResetQA","Reset QA Session",5)
        local cancel=newButton(body,"CancelReset","Cancel reset",6)
        connectAction(scope,header,function()
            if not check() then return end
            body.Visible=not body.Visible;header.Text=body.Visible and "▼ QA" or "▶ QA"
        end)
        connectAction(scope,enableButton,function() api:enable(not enabled) end)
        connectAction(scope,openButton,function() api:open() end)
        connectAction(scope,closeButton,function() api:close() end)
        connectAction(scope,returnButton,function() api:returnToOriginal() end)
        connectAction(scope,resetButton,function() if confirmReset then api:confirmReset() else api:requestReset() end end)
        connectAction(scope,cancel,function() api:cancelReset() end)
        scope:connect(category.Destroying,function() category=nil;api:destroy() end)
        scope:connect(player.Destroying,function() api:destroy() end)
        scope:connect(player:GetAttributeChangedSignal(qaAuthAttribute),function()
            if not authorized() then revoke() end;refresh()
        end)
        for _,obj in ipairs({originalRoot,settings,host,screen}) do
            scope:connect(obj.Destroying,function() api:destroy() end)
            scope:connect(obj.AncestryChanged,function()
                if not originalRoot:IsDescendantOf(pg) or not settings:IsDescendantOf(originalRoot)
                    or not host:IsDescendantOf(pg) or host:FindFirstAncestorOfClass("ScreenGui")~=screen then api:destroy() end
            end)
        end
        for _,key in ipairs({"PrivateQAApproved","ProviderMode"}) do
            scope:connect(screen:GetAttributeChangedSignal(key),function() if not authorized() then revoke() end;refresh() end)
        end
        assert(api:setTheme(palette));refresh()
    end)
    if not built then api:destroy();return nil,"QA_INTEGRATION_UI_FAILED" end
    return table.freeze(api)
end
